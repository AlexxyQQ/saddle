import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/care_settings.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class GetCareSettingsUseCase {
  const GetCareSettingsUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  ResultFuture<CareSettings> call() => _repository.settings();
}
