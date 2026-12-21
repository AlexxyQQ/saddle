import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/storage/database/app_database.dart';
import '../../helpers/drive_failure_mapper.dart';

@lazySingleton
class DriveBackupSnapshot {
  const DriveBackupSnapshot({required AppDatabase database})
    : _database = database;

  static const int oldestRestorableSchema = 5;

  final AppDatabase _database;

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
    if (tables.values.every((rows) => rows.isEmpty)) {
      throw const CacheMissException();
    }
    return jsonEncode({'schema': _database.schemaVersion, 'tables': tables});
  });

  Future<void> replace({required String contents}) async {
    final rows = _decode(contents: contents);
    await _database.transaction(() async {
      for (final table in _tables.reversed) {
        await _database.customStatement(
          'DELETE FROM "${table.actualTableName}"',
        );
      }
      for (final table in _tables) {
        final name = table.actualTableName;
        await _database.batch((batch) {
          for (final row in rows[name]!) {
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
  }

  Map<String, List<Map<String, Object?>>> _decode({required String contents}) {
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
    return {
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
