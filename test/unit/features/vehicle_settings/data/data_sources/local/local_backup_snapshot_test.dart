import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/local_backup_snapshot.dart';

import '../../../../../../helpers/in_memory_preferences_store.dart';

void main() {
  late AppDatabase source;
  late AppDatabase target;
  late InMemoryPreferencesStore sourcePrefs;
  late InMemoryPreferencesStore targetPrefs;
  late LocalBackupSnapshot backup;
  late LocalBackupSnapshot restore;

  setUpAll(() {
    final previous = driftRuntimeOptions.dontWarnAboutMultipleDatabases;
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    addTearDown(() {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = previous;
    });
  });

  setUp(() {
    source = AppDatabase(executor: NativeDatabase.memory());
    target = AppDatabase(executor: NativeDatabase.memory());
    sourcePrefs = InMemoryPreferencesStore();
    targetPrefs = InMemoryPreferencesStore();
    backup = LocalBackupSnapshot(database: source, preferences: sourcePrefs);
    restore = LocalBackupSnapshot(database: target, preferences: targetPrefs);
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  test('exports and restores all database tables and user preferences', () async {
    await source.customStatement(
      "INSERT INTO bikes (address, name, added) VALUES ('AA:01', 'Comet', 1)",
    );
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    await source.customStatement(
      'INSERT INTO samples (ride, t, latitude, longitude) VALUES (7, 1, 27.7, 85.3)',
    );
    await source.customStatement(
      'INSERT INTO route_points (ride, t, latitude, longitude, speed) '
      'VALUES (7, 1, 27.7, 85.3, 30.0)',
    );
    await source.customStatement(
      'INSERT INTO stops (ride, start, end_t, latitude, longitude) '
      'VALUES (7, 1, 2, 27.7, 85.3)',
    );
    await source.customStatement(
      "INSERT INTO turns (ride, t, maneuver) VALUES (7, 1, 'left')",
    );
    await source.customStatement(
      'INSERT INTO fills (id, bike, t, odo, litres, full, auto) '
      "VALUES (1, 'AA:01', 1, 100, 4.5, 1, 0)",
    );
    await source.customStatement(
      "INSERT INTO items (bike, item, every_km, done_odo) VALUES ('AA:01', 'oil', 3000, 100)",
    );
    await source.customStatement(
      "INSERT INTO readings (bike, t, odo) VALUES ('AA:01', 1, 100)",
    );
    await source.customStatement(
      "INSERT INTO odometer_marks VALUES ('AA:01', 500, 3)",
    );
    await source.customStatement(
      'INSERT INTO missed_rides (id, bike, from_odo, to_odo, from_t, to_t) '
      "VALUES (4, 'AA:01', 100, 500, 1, 3)",
    );

    await sourcePrefs.setString(
      key: 'vehicle.display',
      value: '{"riderName":"Alex"}',
    );
    await sourcePrefs.setString(key: 'garage.selected', value: 'AA:01');
    await sourcePrefs.setString(key: 'care.lowFuelKm', value: '45');
    await sourcePrefs.setString(key: 'dashboard.parked', value: '{"lat":27.7}');
    await sourcePrefs.setString(
      key: 'dashboard.telemetry.AA:01',
      value: '{"odometerKm":120}',
    );
    await sourcePrefs.setString(key: 'prefs.locale', value: 'ne-NP');
    await sourcePrefs.setBool(key: 'care.refuelDetect', value: false);
    await sourcePrefs.setBool(key: 'care.lowFuelAlert', value: true);
    await sourcePrefs.setBool(key: 'care.reminders', value: false);
    await sourcePrefs.setBool(key: 'analytics.recordRides', value: true);
    await sourcePrefs.setBool(key: 'app_notifications_enabled', value: false);
    await sourcePrefs.setBool(key: 'vehicle.search.enabled', value: true);
    await sourcePrefs.setString(
      key: 'driveBackup.email',
      value: 'secret@x.com',
    );

    final exported = await backup.export();
    await restore.replace(contents: exported);

    expect((await target.select(target.bikesTable).get()).single.name, 'Comet');
    expect((await target.select(target.ridesTable).get()).single.id, 7);
    expect(
      (await target.select(target.samplesTable).get()).single.latitude,
      27.7,
    );
    expect(
      (await target.select(target.routePointsTable).get()).single.latitude,
      27.7,
    );
    expect((await target.select(target.stopsTable).get()).single.ride, 7);
    expect((await target.select(target.turnsTable).get()).single.ride, 7);
    expect((await target.select(target.fillsTable).get()).single.litres, 4.5);
    expect((await target.select(target.itemsTable).get()).single.item, 'oil');
    expect((await target.select(target.readingsTable).get()).single.odo, 100);
    expect(
      (await target.select(target.odometerMarksTable).get()).single.odo,
      500,
    );
    expect((await target.select(target.missedRidesTable).get()).single.id, 4);

    expect(
      targetPrefs.getString(key: 'vehicle.display'),
      '{"riderName":"Alex"}',
    );
    expect(targetPrefs.getString(key: 'garage.selected'), 'AA:01');
    expect(targetPrefs.getString(key: 'care.lowFuelKm'), '45');
    expect(targetPrefs.getString(key: 'dashboard.parked'), '{"lat":27.7}');
    expect(
      targetPrefs.getString(key: 'dashboard.telemetry.AA:01'),
      '{"odometerKm":120}',
    );
    expect(targetPrefs.getString(key: 'prefs.locale'), 'ne-NP');
    expect(targetPrefs.getBool(key: 'care.refuelDetect'), isFalse);
    expect(targetPrefs.getBool(key: 'care.lowFuelAlert'), isTrue);
    expect(targetPrefs.getBool(key: 'care.reminders'), isFalse);
    expect(targetPrefs.getBool(key: 'analytics.recordRides'), isTrue);
    expect(targetPrefs.getBool(key: 'app_notifications_enabled'), isFalse);
    expect(targetPrefs.getBool(key: 'vehicle.search.enabled'), isTrue);
    expect(targetPrefs.getString(key: 'driveBackup.email'), isNull);
  });

  test('exports when only user preferences are present', () async {
    await sourcePrefs.setString(key: 'prefs.locale', value: 'en-GB');

    await restore.replace(contents: await backup.export());

    expect(targetPrefs.getString(key: 'prefs.locale'), 'en-GB');
  });

  test('restores legacy snapshots without a preferences block', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    final snapshot = jsonDecode(await backup.export()) as Map<String, Object?>
      ..remove('preferences');

    await restore.replace(contents: jsonEncode(snapshot));

    expect((await target.select(target.ridesTable).get()).single.id, 7);
  });

  test('rejects unknown preference keys on restore', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    final snapshot = jsonDecode(await backup.export()) as Map<String, Object?>;
    snapshot['preferences'] = {'auth.token_pair': 'injected'};

    await expectLater(
      restore.replace(contents: jsonEncode(snapshot)),
      throwsA(isA<ParseException>()),
    );
  });

  test('refuses to create an empty snapshot', () async {
    await expectLater(backup.export(), throwsA(isA<CacheMissException>()));
  });
}
