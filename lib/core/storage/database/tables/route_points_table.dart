import 'package:drift/drift.dart';

@DataClassName('RoutePointRow')
@TableIndex(name: 'route_points_ride', columns: {#ride, #t})
class RoutePointsTable extends Table {
  @override
  String get tableName => 'route_points';

  IntColumn get ride => integer()();
  IntColumn get t => integer()();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
  RealColumn get speed => real()();
  RealColumn get accuracy => real().nullable()();
}
