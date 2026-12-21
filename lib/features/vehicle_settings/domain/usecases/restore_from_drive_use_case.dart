import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/drive_backup_repository.dart';

@lazySingleton
class RestoreFromDriveUseCase {
  const RestoreFromDriveUseCase({required IDriveBackupRepository repository})
    : _repository = repository;

  final IDriveBackupRepository _repository;

  ResultFuture<void> call() => _repository.restore();
}
