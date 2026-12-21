import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/app_preferences_repository.dart';

@lazySingleton
class SetHasOnboardedUseCase {
  const SetHasOnboardedUseCase({required IAppPreferencesRepository repository})
    : _repository = repository;

  final IAppPreferencesRepository _repository;

  ResultFuture<void> call({required bool value}) =>
      _repository.setHasOnboarded(value: value);
}
