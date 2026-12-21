import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/drive_ride_saves_data_source.dart';

void main() {
  test('reports saved rides and ignores edits', () async {
    final database = AppDatabase(executor: NativeDatabase.memory());
    addTearDown(database.close);
    var saves = 0;
    final subscription = DriveRideSavesDataSource(
      database: database,
    ).watch().listen((_) => saves++);
    addTearDown(subscription.cancel);

    await database.customInsert(
      'INSERT INTO rides (id, start, end_t) VALUES (7, 1, 2)',
      updates: {database.ridesTable},
    );
    await database.customUpdate(
      'UPDATE rides SET starred = 1 WHERE id = 7',
      updates: {database.ridesTable},
      updateKind: UpdateKind.update,
    );
    await database.customUpdate(
      'DELETE FROM rides',
      updates: {database.ridesTable},
      updateKind: UpdateKind.delete,
    );
    await pumpEventQueue();

    expect(saves, 1);
  });
}
