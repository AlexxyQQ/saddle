import '../../../../core/error/typedef.dart';
import '../entities/local_backup_status.dart';
import '../enums/local_backup_trigger.dart';

abstract interface class ILocalBackupRepository {
  LocalBackupStatus get status;

  Stream<LocalBackupStatus> watchStatus();

  ResultFuture<LocalBackupStatus> refresh();

  ResultFuture<DateTime> backup({required LocalBackupTrigger trigger});

  ResultFuture<DateTime> exportFile();

  ResultFuture<void> restore();

  ResultFuture<void> setAutoBackup({required bool enabled});

  Future<void> dispose();
}
