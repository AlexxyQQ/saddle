import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/local_backup_repository.dart';

@lazySingleton
class RestoreLocalBackupUseCase {
  const RestoreLocalBackupUseCase({required ILocalBackupRepository repository})
    : _repository = repository;

  final ILocalBackupRepository _repository;

  ResultFuture<void> call() => _repository.restore();
}
