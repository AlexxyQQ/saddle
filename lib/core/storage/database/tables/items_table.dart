import 'package:drift/drift.dart';

@DataClassName('ItemRow')
class ItemsTable extends Table {
  @override
  String get tableName => 'items';

  TextColumn get bike => text()();
  TextColumn get item => text()();
  IntColumn get everyKm => integer().named('every_km').nullable()();
  IntColumn get doneOdo => integer().named('done_odo').nullable()();
  TextColumn get due => text().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {bike, item};
}
