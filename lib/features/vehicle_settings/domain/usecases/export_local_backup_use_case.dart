import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/local_backup_repository.dart';

@lazySingleton
class ExportLocalBackupUseCase {
  const ExportLocalBackupUseCase({required ILocalBackupRepository repository})
    : _repository = repository;

  final ILocalBackupRepository _repository;

  ResultFuture<DateTime> call() => _repository.exportFile();
}
