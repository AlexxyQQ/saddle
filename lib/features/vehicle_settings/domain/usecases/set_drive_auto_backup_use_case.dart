import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/drive_backup_repository.dart';

@lazySingleton
class SetDriveAutoBackupUseCase {
  const SetDriveAutoBackupUseCase({required IDriveBackupRepository repository})
    : _repository = repository;

  final IDriveBackupRepository _repository;

  ResultFuture<void> call({required bool enabled}) =>
      _repository.setAutoBackup(enabled: enabled);
}
