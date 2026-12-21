import 'package:injectable/injectable.dart';

import '../entities/drive_backup_status.dart';
import '../repositories/drive_backup_repository.dart';

@lazySingleton
class WatchDriveBackupStatusUseCase {
  const WatchDriveBackupStatusUseCase({
    required IDriveBackupRepository repository,
  }) : _repository = repository;

  final IDriveBackupRepository _repository;

  Stream<DriveBackupStatus> call() => _repository.watchStatus();
}
