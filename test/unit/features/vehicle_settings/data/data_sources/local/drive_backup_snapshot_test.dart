import 'dart:convert';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/drive_backup_snapshot.dart';

void main() {
  late AppDatabase source;
  late AppDatabase target;
  late DriveBackupSnapshot backup;
  late DriveBackupSnapshot restore;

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
    backup = DriveBackupSnapshot(database: source);
    restore = DriveBackupSnapshot(database: target);
  });

  tearDown(() async {
    await source.close();
    await target.close();
  });

  test('restores rides and their GPS samples together', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    await source.customStatement(
      'INSERT INTO samples (ride, t, latitude, longitude) VALUES (7, 1, 27.7, 85.3)',
    );

    await restore.replace(contents: await backup.export());

    expect((await target.select(target.ridesTable).get()).single.id, 7);
    final point = (await target.select(target.samplesTable).get()).single;
    expect(point.latitude, 27.7);
    expect(point.longitude, 85.3);
  });

  test('replaces records already on the device', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    await target.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (9, 1, 2)',
    );

    await restore.replace(contents: await backup.export());

    expect((await target.select(target.ridesTable).get()).single.id, 7);
  });

  test('rolls back all inserts when a later table is malformed', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    final snapshot = jsonDecode(await backup.export()) as Map<String, Object?>;
    final tables = snapshot['tables']! as Map<String, Object?>;
    tables['samples'] = <Object?>['invalid row'];

    await target.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (9, 1, 2)',
    );

    await expectLater(
      restore.replace(contents: jsonEncode(snapshot)),
      throwsA(isA<ParseException>()),
    );

    expect((await target.select(target.ridesTable).get()).single.id, 9);
  });

  Future<Map<String, Object?>> backupOfSchema5() async {
    await source.customStatement(
      "INSERT INTO bikes (address, name, added) VALUES ('AA:01', 'Comet', 1)",
    );
    final snapshot = jsonDecode(await backup.export()) as Map<String, Object?>;
    final tables = snapshot['tables']! as Map<String, Object?>
      ..remove('missed_rides')
      ..remove('odometer_marks');
    for (final row in tables['bikes']! as List<Object?>) {
      (row! as Map<String, Object?>)
        ..remove('fuel_anchor_odo')
        ..remove('fuel_anchor_litres');
    }
    snapshot['schema'] = 5;
    return snapshot;
  }

  test('restores a backup from before the fuel anchor columns', () async {
    await restore.replace(contents: jsonEncode(await backupOfSchema5()));

    final bike = (await target.select(target.bikesTable).get()).single;
    expect(bike.name, 'Comet');
    expect(bike.fuelAnchorLitres, isNull);
  });

  test('restores pending gaps and odometer marks', () async {
    await source.customStatement(
      "INSERT INTO odometer_marks VALUES ('A', 500, 3)",
    );
    await source.customStatement(
      'INSERT INTO missed_rides (id, bike, from_odo, to_odo, from_t, to_t) '
      "VALUES (4, 'A', 100, 500, 1, 3)",
    );

    await restore.replace(contents: await backup.export());

    expect(
      (await target.select(target.odometerMarksTable).get()).single.odo,
      500,
    );
    expect((await target.select(target.missedRidesTable).get()).single.id, 4);
  });

  test('restores a version 5 backup without the newer records', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    final snapshot = jsonDecode(await backup.export()) as Map<String, Object?>;
    final tables = snapshot['tables']! as Map<String, Object?>;
    snapshot['schema'] = 5;
    tables
      ..remove('missed_rides')
      ..remove('odometer_marks');
    ((tables['rides']! as List<Object?>).single! as Map<String, Object?>)
        .remove('unconnected');
    await target.customStatement(
      "INSERT INTO odometer_marks VALUES ('A', 500, 3)",
    );

    await restore.replace(contents: jsonEncode(snapshot));

    final ride = (await target.select(target.ridesTable).get()).single;
    expect((ride.id, ride.unconnected), (7, false));
    expect(await target.select(target.odometerMarksTable).get(), isEmpty);
  });

  test('refuses a backup from another schema range', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    final snapshot = jsonDecode(await backup.export()) as Map<String, Object?>;

    for (final schema in [4, source.schemaVersion + 1, null]) {
      snapshot['schema'] = schema;
      await expectLater(
        restore.replace(contents: jsonEncode(snapshot)),
        throwsA(isA<ValidationException>()),
      );
    }
  });

  test('a current backup missing a column is corrupt', () async {
    await source.customStatement(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
    );
    final snapshot = jsonDecode(await backup.export()) as Map<String, Object?>;
    final tables = snapshot['tables']! as Map<String, Object?>;
    ((tables['rides']! as List<Object?>).single! as Map<String, Object?>)
        .remove('unconnected');

    await expectLater(
      restore.replace(contents: jsonEncode(snapshot)),
      throwsA(isA<ParseException>()),
    );
  });

  test('refuses to create an empty snapshot', () async {
    await expectLater(backup.export(), throwsA(isA<CacheMissException>()));
  });
}
