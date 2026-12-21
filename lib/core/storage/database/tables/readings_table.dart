import 'package:drift/drift.dart';

@DataClassName('ReadingRow')
class ReadingsTable extends Table {
  @override
  String get tableName => 'readings';

  TextColumn get bike => text()();
  IntColumn get odo => integer().nullable()();
  IntColumn get fuel => integer().nullable()();
  IntColumn get t => integer()();

  @override
  Set<Column<Object>> get primaryKey => {bike};
}
