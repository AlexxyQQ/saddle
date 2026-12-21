import 'package:drift/drift.dart';

@DataClassName('SampleRow')
@TableIndex(name: 'samples_ride', columns: {#ride, #t})
class SamplesTable extends Table {
  @override
  String get tableName => 'samples';

  IntColumn get ride => integer()();
  IntColumn get t => integer()();
  RealColumn get latitude => real().nullable()();
  RealColumn get longitude => real().nullable()();
  IntColumn get speed => integer().nullable()();
  IntColumn get odo => integer().nullable()();
  IntColumn get trip => integer().nullable()();
  IntColumn get fuel => integer().nullable()();
  IntColumn get rangeKm => integer().named('range_km').nullable()();
  IntColumn get rpm => integer().nullable()();
  IntColumn get instEco => integer().named('inst_eco').nullable()();
  IntColumn get avgEco => integer().named('avg_eco').nullable()();
  IntColumn get navLeft => integer().named('nav_left').nullable()();
}
