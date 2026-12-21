import 'package:drift/drift.dart';

@DataClassName('TurnRow')
@TableIndex(name: 'turns_ride', columns: {#ride, #t})
class TurnsTable extends Table {
  @override
  String get tableName => 'turns';

  IntColumn get ride => integer()();
  IntColumn get t => integer()();
  TextColumn get instruction => text().nullable()();
  TextColumn get maneuver => text().nullable()();
  IntColumn get toTurn => integer().named('to_turn').nullable()();
  IntColumn get leftM => integer().named('left_m').nullable()();
}
