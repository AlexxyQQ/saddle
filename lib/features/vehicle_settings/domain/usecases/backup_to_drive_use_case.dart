import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../enums/drive_backup_trigger.dart';
import '../repositories/drive_backup_repository.dart';

@lazySingleton
class BackupToDriveUseCase {
  const BackupToDriveUseCase({required IDriveBackupRepository repository})
    : _repository = repository;

  final IDriveBackupRepository _repository;

  ResultFuture<DateTime> call() =>
      _repository.backup(trigger: DriveBackupTrigger.manual);
}
