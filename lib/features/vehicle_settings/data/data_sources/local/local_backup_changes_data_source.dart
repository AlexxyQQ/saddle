import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/storage/database/app_database.dart';

@lazySingleton
class LocalBackupChangesDataSource {
  const LocalBackupChangesDataSource({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Stream<void> watch() => _database
      .tableUpdates(
        TableUpdateQuery.onAllTables([
          _database.bikesTable,
          _database.ridesTable,
          _database.fillsTable,
          _database.itemsTable,
          _database.readingsTable,
          _database.missedRidesTable,
          _database.odometerMarksTable,
          _database.stopsTable,
          _database.turnsTable,
        ]),
      )
      .map((_) {});
}
