import 'package:drift/drift.dart';

@DataClassName('RideRow')
@TableIndex(name: 'rides_start', columns: {#start})
class RidesTable extends Table {
  @override
  String get tableName => 'rides';

  IntColumn get id => integer().autoIncrement()();
  IntColumn get start => integer()();
  IntColumn get endT => integer().named('end_t')();
  BoolColumn get demo => boolean().withDefault(const Constant(false))();
  IntColumn get distanceM => integer().named('distance_m').nullable()();
  IntColumn get durationS => integer().named('duration_s').nullable()();
  IntColumn get movingS => integer().named('moving_s').nullable()();
  IntColumn get maxSpeed => integer().named('max_speed').nullable()();
  RealColumn get avgSpeed => real().named('avg_speed').nullable()();
  RealColumn get avgEconomy => real().named('avg_economy').nullable()();
  IntColumn get fuelUsed => integer().named('fuel_used').nullable()();
  IntColumn get odoStart => integer().named('odo_start').nullable()();
  IntColumn get odoEnd => integer().named('odo_end').nullable()();
  TextColumn get bands => text().nullable()();
  TextColumn get hours => text().nullable()();
  IntColumn get mapsM => integer().named('maps_m').nullable()();
  IntColumn get odoM => integer().named('odo_m').nullable()();
  IntColumn get speedM => integer().named('speed_m').nullable()();
  IntColumn get navS => integer().named('nav_s').nullable()();
  TextColumn get bike => text().nullable()();
  TextColumn get name => text().nullable()();
  BoolColumn get starred => boolean().withDefault(const Constant(false))();
  TextColumn get fromPlace => text().named('from_place').nullable()();
  TextColumn get toPlace => text().named('to_place').nullable()();
  IntColumn get gpsM => integer().named('gps_m').nullable()();
  BoolColumn get unconnected => boolean().withDefault(const Constant(false))();
}
