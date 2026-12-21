import 'package:drift/drift.dart';

@DataClassName('MissedRideRow')
class MissedRidesTable extends Table {
  @override
  String get tableName => 'missed_rides';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get bike => text()();
  IntColumn get fromOdo => integer().named('from_odo')();
  IntColumn get toOdo => integer().named('to_odo')();
  IntColumn get fromT => integer().named('from_t')();
  IntColumn get toT => integer().named('to_t')();
  BoolColumn get prompted => boolean().withDefault(const Constant(false))();
}
