import 'package:flutter/widgets.dart';

abstract final class AppLocales {
  static const Locale en = Locale('en', 'GB');
  static const Locale ne = Locale('ne', 'NP');

  static const List<Locale> appLocales = [en, ne];

  static const Locale fallback = en;

  static Locale parseTag({required String tag}) {
    final parts = tag.split(RegExp('[-_]'));
    String? script;
    String? country;
    for (final part in parts.skip(1)) {
      if (part.length == 4) {
        script = part;
      } else if (part.isNotEmpty) {
        country = part;
      }
    }
    return Locale.fromSubtags(
      languageCode: parts.first,
      scriptCode: script,
      countryCode: country,
    );
  }

  static Locale? match({required Locale locale}) {
    for (final supported in appLocales) {
      if (supported.languageCode == locale.languageCode &&
          supported.countryCode == locale.countryCode) {
        return supported;
      }
    }
    for (final supported in appLocales) {
      if (supported.languageCode == locale.languageCode) {
        return supported;
      }
    }
    return null;
  }

  static Locale resolveStart({
    required String? savedTag,
    required Locale deviceLocale,
  }) {
    if (savedTag != null && savedTag.isNotEmpty) {
      final saved = match(locale: parseTag(tag: savedTag));
      if (saved != null) {
        return saved;
      }
    }
    return match(locale: deviceLocale) ?? fallback;
  }
}
