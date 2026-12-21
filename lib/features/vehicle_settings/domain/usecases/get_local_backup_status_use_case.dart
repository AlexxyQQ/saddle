import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/local_backup_status.dart';
import '../repositories/local_backup_repository.dart';

@lazySingleton
class GetLocalBackupStatusUseCase {
  const GetLocalBackupStatusUseCase({
    required ILocalBackupRepository repository,
  }) : _repository = repository;

  final ILocalBackupRepository _repository;

  LocalBackupStatus get current => _repository.status;

  ResultFuture<LocalBackupStatus> call() => _repository.refresh();
}
