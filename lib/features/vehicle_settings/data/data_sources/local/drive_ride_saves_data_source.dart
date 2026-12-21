import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/storage/database/app_database.dart';

@lazySingleton
class DriveRideSavesDataSource {
  const DriveRideSavesDataSource({required AppDatabase database})
    : _database = database;

  final AppDatabase _database;

  Stream<void> watch() => _database
      .tableUpdates(
        TableUpdateQuery.onTable(
          _database.ridesTable,
          limitUpdateKind: UpdateKind.insert,
        ),
      )
      .map((_) {});
}
