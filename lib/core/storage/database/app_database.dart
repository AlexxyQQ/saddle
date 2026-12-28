import 'package:drift/drift.dart';

import 'tables/bikes_table.dart';
import 'tables/fills_table.dart';
import 'tables/items_table.dart';
import 'tables/missed_rides_table.dart';
import 'tables/odometer_marks_table.dart';
import 'tables/readings_table.dart';
import 'tables/rides_table.dart';
import 'tables/route_points_table.dart';
import 'tables/samples_table.dart';
import 'tables/stops_table.dart';
import 'tables/turns_table.dart';

export 'tables/bikes_table.dart';
export 'tables/fills_table.dart';
export 'tables/items_table.dart';
export 'tables/missed_rides_table.dart';
export 'tables/odometer_marks_table.dart';
export 'tables/readings_table.dart';
export 'tables/rides_table.dart';
export 'tables/route_points_table.dart';
export 'tables/samples_table.dart';
export 'tables/stops_table.dart';
export 'tables/turns_table.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    RidesTable,
    SamplesTable,
    TurnsTable,
    FillsTable,
    ItemsTable,
    ReadingsTable,
    BikesTable,
    RoutePointsTable,
    StopsTable,
    MissedRidesTable,
    OdometerMarksTable,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase({required QueryExecutor executor}) : super(executor);

  static const String fileName = 'saddle';

  @override
  int get schemaVersion => 6;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) => migrator.createAll(),
    onUpgrade: (migrator, from, to) async {
      if (from > to) {
        throw StateError(
          'Cannot downgrade database schema from version $from to $to.',
        );
      }
      await transaction(() async {
        if (from < 2) {
          await migrator.addColumn(bikesTable, bikesTable.bleName);
          await customStatement('UPDATE bikes SET ble_name = name');
        }
        if (from < 3) {
          for (final column in <GeneratedColumn<Object>>[
            bikesTable.registration,
            bikesTable.purchaseDate,
            bikesTable.purchaseOdometerKm,
            bikesTable.tankLitres,
            bikesTable.ratedKmpl,
            bikesTable.learnedKmpl,
            bikesTable.fullRangeKm,
            bikesTable.lastServiceDate,
            bikesTable.lastServiceOdometerKm,
            bikesTable.serviceIntervalKm,
            bikesTable.serviceIntervalMonths,
            bikesTable.insuranceExpiry,
            bikesTable.pucExpiry,
            bikesTable.notes,
          ]) {
            await migrator.addColumn(bikesTable, column);
          }
        }
        if (from < 4) {
          await migrator.addColumn(samplesTable, samplesTable.latitude);
          await migrator.addColumn(samplesTable, samplesTable.longitude);
        }
        if (from < 5) {
          await migrator.addColumn(ridesTable, ridesTable.gpsM);
          await migrator.createTable(routePointsTable);
          await migrator.createTable(stopsTable);
          await migrator.createIndex(routePointsRide);
          await migrator.createIndex(stopsRide);
        }
        if (from < 6) {
          await migrator.addColumn(
            bikesTable,
            bikesTable.fuelAnchorOdometerTenths,
          );
          await migrator.addColumn(bikesTable, bikesTable.fuelAnchorLitres);
          await migrator.addColumn(ridesTable, ridesTable.unconnected);
          await migrator.createTable(missedRidesTable);
          await migrator.createTable(odometerMarksTable);
          await customStatement(
            'INSERT INTO odometer_marks (bike, odo, t) '
            'SELECT bike, odo, t FROM readings WHERE odo > 0',
          );
        }
      });
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      await customStatement('PRAGMA busy_timeout = 5000');
    },
  );
}
