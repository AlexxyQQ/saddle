import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/app_preferences_repository.dart';

@lazySingleton
class SetLocaleTagUseCase {
  const SetLocaleTagUseCase({required IAppPreferencesRepository repository})
    : _repository = repository;

  final IAppPreferencesRepository _repository;

  ResultFuture<void> call({required String localeTag}) =>
      _repository.setLocaleTag(localeTag: localeTag);
}
