import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/local_backup_repository.dart';

@lazySingleton
class SetLocalAutoBackupUseCase {
  const SetLocalAutoBackupUseCase({required ILocalBackupRepository repository})
    : _repository = repository;

  final ILocalBackupRepository _repository;

  ResultFuture<void> call({required bool enabled}) =>
      _repository.setAutoBackup(enabled: enabled);
}
