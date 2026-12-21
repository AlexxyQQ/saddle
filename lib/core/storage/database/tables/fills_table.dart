import 'package:drift/drift.dart';

@DataClassName('FillRow')
class FillsTable extends Table {
  @override
  String get tableName => 'fills';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get bike => text().nullable()();
  IntColumn get t => integer()();
  IntColumn get odo => integer()();
  RealColumn get litres => real().nullable()();
  RealColumn get cost => real().nullable()();
  BoolColumn get full => boolean()();
  BoolColumn get auto => boolean()();
}
