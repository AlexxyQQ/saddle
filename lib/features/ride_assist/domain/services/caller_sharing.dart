import '../../../../core/error/typedef.dart';
import '../enums/caller_sharing_status.dart';

abstract interface class ICallerSharing {
  CallerSharingStatus get current;

  Stream<CallerSharingStatus> watch();

  void start();

  ResultFuture<void> setEnabled({required bool enabled});

  Future<void> dispose();
}
