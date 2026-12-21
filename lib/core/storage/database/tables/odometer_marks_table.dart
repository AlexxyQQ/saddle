import 'package:drift/drift.dart';

@DataClassName('OdometerMarkRow')
class OdometerMarksTable extends Table {
  @override
  String get tableName => 'odometer_marks';

  TextColumn get bike => text()();
  IntColumn get odo => integer()();
  IntColumn get t => integer()();

  @override
  Set<Column<Object>> get primaryKey => {bike};
}
