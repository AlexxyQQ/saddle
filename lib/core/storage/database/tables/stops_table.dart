import 'package:drift/drift.dart';

@DataClassName('StopRow')
@TableIndex(name: 'stops_ride', columns: {#ride, #start})
class StopsTable extends Table {
  @override
  String get tableName => 'stops';

  IntColumn get ride => integer()();
  IntColumn get start => integer()();
  IntColumn get endT => integer().named('end_t')();
  RealColumn get latitude => real()();
  RealColumn get longitude => real()();
}
