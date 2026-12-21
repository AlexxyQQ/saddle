import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../enums/local_backup_trigger.dart';
import '../repositories/local_backup_repository.dart';

@lazySingleton
class BackupLocallyUseCase {
  const BackupLocallyUseCase({required ILocalBackupRepository repository})
    : _repository = repository;

  final ILocalBackupRepository _repository;

  ResultFuture<DateTime> call() =>
      _repository.backup(trigger: LocalBackupTrigger.manual);
}
