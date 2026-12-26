import 'dart:ui';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../../../../config/constants/locales/app_locales.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/usecases/get_app_preferences_use_case.dart';
import '../../domain/usecases/set_locale_tag_use_case.dart';

part 'locale_state.dart';

@injectable
class LocaleCubit extends Cubit<LocaleState> {
  LocaleCubit({
    required SetLocaleTagUseCase setLocaleTag,
    required GetAppPreferencesUseCase getPreferences,
    @factoryParam required Locale startLocale,
  }) : _setLocaleTag = setLocaleTag,
       super(
         LocaleState(
           currentLocale: startLocale,
           followsSystem: getPreferences().localeTag == null,
         ),
       );

  final SetLocaleTagUseCase _setLocaleTag;

  Future<void> changeLocale({required Locale locale}) async {
    final supported = AppLocales.match(locale: locale);
    if (supported == null) {
      AppLogger.warning(
        'Unsupported locale ${locale.toLanguageTag()} ignored',
        name: 'LocaleCubit',
      );
      return;
    }
    emit(LocaleState(currentLocale: supported));
    await _persist(tag: supported.toLanguageTag());
  }

  Future<void> useSystemLocale({required Locale deviceLocale}) async {
    emit(
      LocaleState(
        currentLocale:
            AppLocales.match(locale: deviceLocale) ?? AppLocales.fallback,
        followsSystem: true,
      ),
    );
    await _persist(tag: '');
  }

  Future<void> _persist({required String tag}) async {
    final result = await _setLocaleTag(localeTag: tag);
    result.match(
      (failure) => AppLogger.warning(
        'Failed to persist locale (${failure.type.name})',
        name: 'LocaleCubit',
      ),
      (_) {},
    );
  }
}
