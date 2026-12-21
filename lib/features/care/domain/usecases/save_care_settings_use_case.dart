import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/care_settings.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class SaveCareSettingsUseCase {
  const SaveCareSettingsUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  ResultFuture<void> call({required CareSettings settings}) =>
      _repository.saveSettings(settings: settings);
}
