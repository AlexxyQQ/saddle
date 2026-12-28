import 'dart:io';

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/storage/database/app_database.dart';

abstract final class _Schema {
  static const rides =
      'CREATE TABLE rides (id INTEGER PRIMARY KEY AUTOINCREMENT, '
      'start INTEGER NOT NULL, end_t INTEGER NOT NULL)';
  static const bikes =
      'CREATE TABLE bikes (address TEXT NOT NULL PRIMARY KEY, '
      'learned_kmpl REAL)';
  static const readings =
      'CREATE TABLE readings (bike TEXT NOT NULL PRIMARY KEY, odo INTEGER, '
      'fuel INTEGER, t INTEGER NOT NULL)';
}

void main() {
  test('version 1 bikes gain a Bluetooth name copied from the name', () async {
    final db = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute('CREATE TABLE samples (ride INTEGER, t INTEGER)')
            ..execute(_Schema.rides)
            ..execute(_Schema.readings)
            ..execute(
              'CREATE TABLE bikes (address TEXT NOT NULL, name TEXT, '
              'model TEXT, added INTEGER NOT NULL, display_code INTEGER, '
              'detected INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (address))',
            )
            ..execute(
              'INSERT INTO bikes (address, name, model, added) '
              "VALUES ('AA:01', 'TVSRDB1', 'raider', 1)",
            )
            ..userVersion = 1;
        },
      ),
    );
    addTearDown(db.close);
    final rows = await db.select(db.bikesTable).get();
    expect(rows.single.name, 'TVSRDB1');
    expect(rows.single.bleName, 'TVSRDB1');
    expect(rows.single.model, 'raider');
  });

  test('version 2 bikes gain an empty profile and keep their data', () async {
    final db = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute('CREATE TABLE samples (ride INTEGER, t INTEGER)')
            ..execute(_Schema.rides)
            ..execute(_Schema.readings)
            ..execute(
              'CREATE TABLE bikes (address TEXT NOT NULL, name TEXT, '
              'model TEXT, ble_name TEXT, added INTEGER NOT NULL, '
              'display_code INTEGER, detected INTEGER NOT NULL DEFAULT 0, '
              'PRIMARY KEY (address))',
            )
            ..execute(
              'INSERT INTO bikes (address, name, model, ble_name, added) '
              "VALUES ('AA:01', 'Comet', 'ntorqU716', 'TVSBT01', 1)",
            )
            ..userVersion = 2;
        },
      ),
    );
    addTearDown(db.close);
    final row = (await db.select(db.bikesTable).get()).single;
    expect(row.name, 'Comet');
    expect(row.bleName, 'TVSBT01');
    expect(row.registration, isNull);
    expect(row.tankLitres, isNull);
    expect(row.learnedKmpl, isNull);
    expect(row.pucExpiry, isNull);
    await (db.update(
      db.bikesTable,
    )).write(const BikesTableCompanion(tankLitres: Value(5.8)));
    expect((await db.select(db.bikesTable).getSingle()).tankLitres, 5.8);
    final version = await db
        .customSelect('PRAGMA user_version')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    expect(version, db.schemaVersion);
  });

  test('version 1 bikes migrate all the way to the profile columns', () async {
    final db = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute('CREATE TABLE samples (ride INTEGER, t INTEGER)')
            ..execute(_Schema.rides)
            ..execute(_Schema.readings)
            ..execute(
              'CREATE TABLE bikes (address TEXT NOT NULL, name TEXT, '
              'model TEXT, added INTEGER NOT NULL, display_code INTEGER, '
              'detected INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (address))',
            )
            ..execute(
              'INSERT INTO bikes (address, name, model, added) '
              "VALUES ('AA:01', 'TVSRDB1', 'raider', 1)",
            )
            ..userVersion = 1;
        },
      ),
    );
    addTearDown(db.close);
    final row = (await db.select(db.bikesTable).get()).single;
    expect(row.bleName, 'TVSRDB1');
    expect(row.notes, isNull);
  });

  test(
    'version 3 ride samples keep their timestamps without a route',
    () async {
      final db = AppDatabase(
        executor: NativeDatabase.memory(
          setup: (raw) {
            raw
              ..execute('CREATE TABLE samples (ride INTEGER, t INTEGER)')
              ..execute(_Schema.rides)
              ..execute(_Schema.bikes)
              ..execute(_Schema.readings)
              ..execute('INSERT INTO samples VALUES (1, 100)')
              ..userVersion = 3;
          },
        ),
      );
      addTearDown(db.close);
      final row = await db
          .customSelect('SELECT t, latitude, longitude FROM samples')
          .getSingle();
      expect(row.read<int>('t'), 100);
      expect(row.readNullable<double>('latitude'), isNull);
      expect(row.readNullable<double>('longitude'), isNull);
    },
  );

  test('version 4 rides gain GPS distance, route points and stops', () async {
    final db = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute('CREATE TABLE samples (ride INTEGER, t INTEGER)')
            ..execute(_Schema.rides)
            ..execute(_Schema.bikes)
            ..execute(_Schema.readings)
            ..execute('INSERT INTO rides (start, end_t) VALUES (1, 2)')
            ..userVersion = 4;
        },
      ),
    );
    addTearDown(db.close);
    final ride = await db
        .customSelect('SELECT start, gps_m FROM rides')
        .getSingle();
    expect(ride.read<int>('start'), 1);
    expect(ride.readNullable<int>('gps_m'), isNull);
    await db
        .into(db.routePointsTable)
        .insert(
          RoutePointsTableCompanion.insert(
            ride: 1,
            t: 1,
            latitude: 27.7,
            longitude: 85.3,
            speed: 12,
          ),
        );
    await db
        .into(db.stopsTable)
        .insert(
          StopsTableCompanion.insert(
            ride: 1,
            start: 1,
            endT: 2,
            latitude: 27.7,
            longitude: 85.3,
          ),
        );
    expect(await db.select(db.routePointsTable).get(), hasLength(1));
    expect(await db.select(db.stopsTable).get(), hasLength(1));
  });

  test('version 5 bikes gain an empty fuel anchor', () async {
    final db = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) {
          raw
            ..execute(_Schema.bikes)
            ..execute(_Schema.rides)
            ..execute(_Schema.readings)
            ..execute("INSERT INTO bikes VALUES ('AA:01', 44.5)")
            ..userVersion = 5;
        },
      ),
    );
    addTearDown(db.close);
    final row = await db
        .customSelect(
          'SELECT learned_kmpl, fuel_anchor_odo, fuel_anchor_litres FROM bikes',
        )
        .getSingle();
    expect(row.read<double>('learned_kmpl'), 44.5);
    expect(row.readNullable<int>('fuel_anchor_odo'), isNull);
    expect(row.readNullable<double>('fuel_anchor_litres'), isNull);
    final version = await db
        .customSelect('PRAGMA user_version')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    expect(version, db.schemaVersion);
  });

  test(
    'version 5 gains missed rides and seeds marks from known odometers',
    () async {
      final db = AppDatabase(
        executor: NativeDatabase.memory(
          setup: (raw) {
            raw
              ..execute(_Schema.bikes)
              ..execute(_Schema.rides)
              ..execute(_Schema.readings)
              ..execute('INSERT INTO rides (start, end_t) VALUES (1, 2)')
              ..execute("INSERT INTO readings VALUES ('AA:01', 12345, 4, 500)")
              ..execute("INSERT INTO readings VALUES ('BB:02', NULL, 3, 600)")
              ..execute("INSERT INTO readings VALUES ('CC:03', 0, 3, 700)")
              ..userVersion = 5;
          },
        ),
      );
      addTearDown(db.close);
      final ride = await db
          .customSelect('SELECT unconnected FROM rides')
          .getSingle();
      expect(ride.read<int>('unconnected'), 0);
      final mark = (await db.select(db.odometerMarksTable).get()).single;
      expect((mark.bike, mark.odo, mark.t), ('AA:01', 12345, 500));
      expect(await db.select(db.missedRidesTable).get(), isEmpty);
    },
  );

  test('a fresh install starts at the current schema', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());
    addTearDown(db.close);
    final version = await db
        .customSelect('PRAGMA user_version')
        .map((row) => row.read<int>('user_version'))
        .getSingle();
    expect(version, db.schemaVersion);
  });

  test('sets busy_timeout when opened', () async {
    final db = AppDatabase(executor: NativeDatabase.memory());
    addTearDown(db.close);
    final timeout = await db
        .customSelect('PRAGMA busy_timeout')
        .map((row) => row.read<int>('timeout'))
        .getSingle();
    expect(timeout, 5000);
  });

  test('rejects opening a database from a newer schema version', () async {
    final db = AppDatabase(
      executor: NativeDatabase.memory(
        setup: (raw) {
          raw.userVersion = 99;
        },
      ),
    );
    addTearDown(db.close);
    await expectLater(
      db.customSelect('SELECT 1').get(),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('downgrade'),
        ),
      ),
    );
  });

  test(
    'rolls back partial schema changes when a migration step fails',
    () async {
      final dir = await Directory.systemTemp.createTemp('saddle_db_test_');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/migrate.sqlite');
      final failing = AppDatabase(
        executor: NativeDatabase(
          file,
          setup: (raw) {
            raw
              ..execute('CREATE TABLE samples (ride INTEGER, t INTEGER)')
              ..execute(_Schema.rides)
              ..execute(
                'CREATE TABLE bikes (address TEXT NOT NULL, name TEXT, '
                'model TEXT, added INTEGER NOT NULL, display_code INTEGER, '
                'detected INTEGER NOT NULL DEFAULT 0, PRIMARY KEY (address))',
              )
              ..userVersion = 1;
          },
        ),
      );
      await expectLater(
        failing.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      await failing.close();

      final rawCheck = NativeDatabase(file);
      await rawCheck.ensureOpen(_NoopQueryExecutorUser(schemaVersion: 1));
      final version = await rawCheck.runSelect('PRAGMA user_version', const []);
      final columns = await rawCheck.runSelect(
        'PRAGMA table_info(bikes)',
        const [],
      );
      final tables = await rawCheck.runSelect(
        "SELECT name FROM sqlite_master WHERE type = 'table'",
        const [],
      );
      await rawCheck.close();

      expect(version.single['user_version'], 1);
      expect(columns.map((row) => row['name']), isNot(contains('ble_name')));
      expect(tables.map((row) => row['name']), isNot(contains('route_points')));
    },
  );
}

class _NoopQueryExecutorUser implements QueryExecutorUser {
  _NoopQueryExecutorUser({required this.schemaVersion});

  @override
  final int schemaVersion;

  @override
  Future<void> beforeOpen(
    QueryExecutor executor,
    OpeningDetails details,
  ) async {}
}
