import 'enums/display_token.dart';

abstract final class DisplayTemplate {
  static final RegExp _placeholder = RegExp(r'\{([a-z|]+)\}');
  static final RegExp _spaces = RegExp(' {2,}');

  static String render({
    required String template,
    required Map<DisplayToken, String?> values,
  }) {
    final byKey = {
      for (final entry in values.entries)
        entry.key.key: entry.value?.trim() ?? '',
    };
    return template
        .replaceAllMapped(_placeholder, (match) {
          for (final key in match.group(1)!.split('|')) {
            final value = byKey[key];
            if (value != null && value.isNotEmpty) {
              return value;
            }
          }
          return '';
        })
        .replaceAll(_spaces, ' ')
        .trim();
  }

  static bool isDynamic({required String template}) =>
      _placeholder.hasMatch(template);
}
