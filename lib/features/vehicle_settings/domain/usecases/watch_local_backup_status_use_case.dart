import 'package:injectable/injectable.dart';

import '../entities/local_backup_status.dart';
import '../repositories/local_backup_repository.dart';

@lazySingleton
class WatchLocalBackupStatusUseCase {
  const WatchLocalBackupStatusUseCase({
    required ILocalBackupRepository repository,
  }) : _repository = repository;

  final ILocalBackupRepository _repository;

  Stream<LocalBackupStatus> call() => _repository.watchStatus();
}
