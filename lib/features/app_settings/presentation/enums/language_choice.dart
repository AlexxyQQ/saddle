import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../config/constants/locales/app_locales.dart';
import '../bloc/locale_cubit.dart';

enum LanguageChoice {
  system,
  english,
  nepali;

  String get label => switch (this) {
    system => LocaleKeys.features_appSettings_language_system.tr(),
    english => LocaleKeys.features_appSettings_language_english.tr(),
    nepali => LocaleKeys.features_appSettings_language_nepali.tr(),
  };

  Locale? get locale => switch (this) {
    system => null,
    english => AppLocales.en,
    nepali => AppLocales.ne,
  };

  static LanguageChoice of({required LocaleState state}) {
    if (state.followsSystem) {
      return system;
    }
    return state.currentLocale.languageCode == AppLocales.ne.languageCode
        ? nepali
        : english;
  }

  Future<void> apply({required LocaleCubit cubit, required Locale device}) {
    final target = locale;
    return target == null
        ? cubit.useSystemLocale(deviceLocale: device)
        : cubit.changeLocale(locale: target);
  }
}
