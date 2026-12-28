import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/services/logger/data/app_logger.dart';
import '../../../../../core/storage/database/app_database.dart';
import '../../../../../core/storage/key_value_stores.dart';
import '../../helpers/drive_failure_mapper.dart';

@lazySingleton
class LocalBackupSnapshot {
  const LocalBackupSnapshot({
    required AppDatabase database,
    required IPreferencesStore preferences,
  }) : _database = database,
       _preferences = preferences;

  static const int oldestRestorableSchema = 5;
  static const String telemetryPrefix = 'dashboard.telemetry.';

  static const List<String> stringPreferenceKeys = [
    'vehicle.display',
    'garage.selected',
    'care.lowFuelKm',
    'dashboard.parked',
    'prefs.locale',
  ];

  static const List<String> boolPreferenceKeys = [
    'care.refuelDetect',
    'care.lowFuelAlert',
    'care.reminders',
    'analytics.recordRides',
    'app_notifications_enabled',
    'vehicle.search.enabled',
  ];

  final AppDatabase _database;
  final IPreferencesStore _preferences;

  Set<String> get _addedSinceOldest => {
    _database.missedRidesTable.actualTableName,
    _database.odometerMarksTable.actualTableName,
  };

  List<TableInfo<Table, Object?>> get _tables => [
    _database.bikesTable,
    _database.ridesTable,
    _database.samplesTable,
    _database.routePointsTable,
    _database.stopsTable,
    _database.turnsTable,
    _database.fillsTable,
    _database.itemsTable,
    _database.readingsTable,
    _database.missedRidesTable,
    _database.odometerMarksTable,
  ];

  Future<String> export() => _database.transaction(() async {
    final tables = <String, List<Map<String, Object?>>>{};
    for (final table in _tables) {
      final rows = await _database
          .customSelect(
            'SELECT * FROM "${table.actualTableName}" ORDER BY rowid',
          )
          .get();
      tables[table.actualTableName] = rows.map((row) => row.data).toList();
    }
    final preferences = _readPreferences(
      bikeRows: tables[_database.bikesTable.actualTableName] ?? const [],
    );
    if (tables.values.every((rows) => rows.isEmpty) && preferences.isEmpty) {
      throw const CacheMissException();
    }
    return jsonEncode({
      'schema': _database.schemaVersion,
      'tables': tables,
      'preferences': preferences,
    });
  });

  Future<void> replace({required String contents}) async {
    final decoded = _decode(contents: contents);
    final existingBikes = await _database
        .customSelect(
          'SELECT address FROM "${_database.bikesTable.actualTableName}"',
        )
        .get();
    final previousPreferences = _readPreferences(
      bikeRows: [
        for (final row in existingBikes) row.data,
        ...?decoded.tables[_database.bikesTable.actualTableName],
      ],
      extraKeys: decoded.preferences?.keys ?? const [],
    );
    await _database.transaction(() async {
      for (final table in _tables.reversed) {
        await _database.customStatement(
          'DELETE FROM "${table.actualTableName}"',
        );
      }
      for (final table in _tables) {
        final name = table.actualTableName;
        await _database.batch((batch) {
          for (final row in decoded.tables[name]!) {
            final columns = row.keys.map((column) => '"$column"').join(', ');
            final placeholders = List.filled(row.length, '?').join(', ');
            batch.customStatement(
              'INSERT INTO "$name" ($columns) VALUES ($placeholders)',
              row.values.toList(),
            );
          }
        });
      }
    });
    _database.notifyUpdates({
      for (final table in _tables)
        TableUpdate.onTable(table, kind: UpdateKind.update),
    });
    if (decoded.preferences case final prefs?) {
      try {
        await _replacePreferences(preferences: prefs);
      } on Object {
        try {
          await _replacePreferences(preferences: previousPreferences);
        } on Object catch (restoreError, stackTrace) {
          AppLogger.warning(
            'Failed to restore previous backup preferences',
            error: restoreError,
            stackTrace: stackTrace,
          );
        }
        rethrow;
      }
    }
  }

  Map<String, Object> _readPreferences({
    required List<Map<String, Object?>> bikeRows,
    Iterable<String> extraKeys = const [],
  }) {
    final result = <String, Object>{};
    for (final key in stringPreferenceKeys) {
      final value = _preferences.getString(key: key);
      if (value != null) {
        result[key] = value;
      }
    }
    for (final key in boolPreferenceKeys) {
      final value = _preferences.getBool(key: key);
      if (value != null) {
        result[key] = value;
      }
    }
    final telemetryKeys = <String>{
      for (final row in bikeRows)
        if (row['address'] case final String address when address.isNotEmpty)
          '$telemetryPrefix$address',
      if (_preferences.getString(key: 'garage.selected') case final String s
          when s.isNotEmpty)
        '$telemetryPrefix$s',
      for (final key in extraKeys)
        if (key.startsWith(telemetryPrefix)) key,
    }.toList()..sort();
    for (final key in telemetryKeys) {
      final value = _preferences.getString(key: key);
      if (value != null) {
        result[key] = value;
      }
    }
    return result;
  }

  Future<void> _replacePreferences({
    required Map<String, Object> preferences,
  }) async {
    await _preferences.removeByPrefix(prefix: telemetryPrefix);
    for (final key in stringPreferenceKeys) {
      final value = preferences[key];
      if (value is String) {
        await _preferences.setString(key: key, value: value);
      } else {
        await _preferences.remove(key: key);
      }
    }
    for (final key in boolPreferenceKeys) {
      final value = preferences[key];
      if (value is bool) {
        await _preferences.setBool(key: key, value: value);
      } else {
        await _preferences.remove(key: key);
      }
    }
    for (final entry in preferences.entries) {
      if (entry.key.startsWith(telemetryPrefix) && entry.value is String) {
        await _preferences.setString(
          key: entry.key,
          value: entry.value as String,
        );
      }
    }
  }

  ({
    Map<String, List<Map<String, Object?>>> tables,
    Map<String, Object>? preferences,
  })
  _decode({required String contents}) {
    final Object? decoded;
    try {
      decoded = jsonDecode(contents);
    } on FormatException catch (error) {
      throw ParseException(debugMessage: 'snapshot json', cause: error);
    }
    if (decoded is! Map<String, Object?> ||
        decoded['tables'] is! Map<String, Object?>) {
      throw const ParseException(debugMessage: 'snapshot shape');
    }
    final schema = decoded['schema'];
    if (schema is! int ||
        schema < oldestRestorableSchema ||
        schema > _database.schemaVersion) {
      throw const ValidationException(
        statusCode: DriveFailureMapper.incompatible,
        debugMessage: 'snapshot schema',
      );
    }
    final tables = decoded['tables']! as Map<String, Object?>;
    final older = schema < _database.schemaVersion;
    final parsedTables = {
      for (final table in _tables)
        table.actualTableName: _rows(
          rows:
              older &&
                  _addedSinceOldest.contains(table.actualTableName) &&
                  !tables.containsKey(table.actualTableName)
              ? const <Object?>[]
              : tables[table.actualTableName],
          columns: table.$columns.map((column) => column.$name).toList(),
          older: older,
        ),
    };
    final parsedPreferences = decoded.containsKey('preferences')
        ? _decodePreferences(raw: decoded['preferences'])
        : null;
    return (tables: parsedTables, preferences: parsedPreferences);
  }

  Map<String, Object> _decodePreferences({required Object? raw}) {
    if (raw is! Map<String, Object?>) {
      throw const ParseException(debugMessage: 'snapshot preferences');
    }
    final parsed = <String, Object>{};
    for (final entry in raw.entries) {
      final key = entry.key;
      final value = entry.value;
      if (stringPreferenceKeys.contains(key) ||
          (key.startsWith(telemetryPrefix) &&
              key.length > telemetryPrefix.length)) {
        if (value is! String) {
          throw const ParseException(
            debugMessage: 'snapshot string preference',
          );
        }
        parsed[key] = value;
      } else if (boolPreferenceKeys.contains(key)) {
        if (value is! bool) {
          throw const ParseException(debugMessage: 'snapshot bool preference');
        }
        parsed[key] = value;
      } else {
        throw const ParseException(debugMessage: 'snapshot preference key');
      }
    }
    return parsed;
  }

  List<Map<String, Object?>> _rows({
    required Object? rows,
    required List<String> columns,
    required bool older,
  }) {
    if (rows is! List<Object?>) {
      throw const ParseException(debugMessage: 'snapshot rows');
    }
    return [
      for (final row in rows)
        if (row is Map<String, Object?> &&
            row.isNotEmpty &&
            row.keys.every(columns.contains) &&
            (older || row.length == columns.length))
          {
            for (final column in columns)
              if (row.containsKey(column))
                column: switch (row[column]) {
                  final Object? value
                      when value == null || value is String || value is num =>
                    value,
                  _ => throw const ParseException(
                    debugMessage: 'snapshot value',
                  ),
                },
          }
        else
          throw const ParseException(debugMessage: 'snapshot row'),
    ];
  }
}
