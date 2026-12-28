import 'package:drift_flutter/drift_flutter.dart';
import 'package:injectable/injectable.dart';

import 'app_database.dart';

@module
abstract class DatabaseModule {
  @LazySingleton(dispose: closeAppDatabase)
  AppDatabase get database =>
      AppDatabase(executor: driftDatabase(name: AppDatabase.fileName));
}

Future<void> closeAppDatabase(AppDatabase db) => db.close();
