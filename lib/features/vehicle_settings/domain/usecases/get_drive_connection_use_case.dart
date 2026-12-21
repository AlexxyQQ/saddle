import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/drive_backup_status.dart';
import '../repositories/drive_backup_repository.dart';

@lazySingleton
class GetDriveConnectionUseCase {
  const GetDriveConnectionUseCase({required IDriveBackupRepository repository})
    : _repository = repository;

  final IDriveBackupRepository _repository;

  DriveBackupStatus get current => _repository.status;

  ResultFuture<DriveBackupStatus> call() => _repository.restoreConnection();
}
