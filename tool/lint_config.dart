import 'dart:convert';
import 'dart:io';

abstract final class LintConfig {
  static String filePath(String name) =>
      "${Platform.environment['FLUTTER_TEMPLATE_TOOL_DIR'] ?? 'tool'}/$name";

  static bool isEnabled({required String rule}) {
    final file = File(filePath('lint_rules.json'));
    if (!file.existsSync()) {
      return true;
    }
    final settings =
        jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    return settings[rule] as bool? ?? true;
  }
}
