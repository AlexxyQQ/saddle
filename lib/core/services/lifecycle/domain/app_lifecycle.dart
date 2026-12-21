import 'enums/app_lifecycle_status.dart';

abstract interface class IAppLifecycle {
  AppLifecycleStatus? get current;

  Stream<AppLifecycleStatus> get changes;

  Future<void> dispose();
}
