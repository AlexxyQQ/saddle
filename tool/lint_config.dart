import 'dart:convert';
import 'dart:io';

abstract final class LintConfig {
  static String filePath(String name) =>
      "${Platform.environment['FLUTTER_TEMPLATE_TOOL_DIR'] ?? 'tool'}/$name";

  static Map<String, bool> readRules({String? path}) {
    final file = File(path ?? filePath('lint_rules.json'));
    if (!file.existsSync()) {
      return const {};
    }
    return parseRules(source: file.readAsStringSync(), sourceName: file.path);
  }

  static Map<String, bool> parseRules({
    required String source,
    String sourceName = 'lint_rules.json',
  }) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException catch (error) {
      throw FormatException('Malformed $sourceName: ${error.message}');
    }
    if (decoded is! Map<String, dynamic>) {
      throw FormatException('Malformed $sourceName: expected a JSON object.');
    }
    final result = <String, bool>{};
    for (final entry in decoded.entries) {
      final value = entry.value;
      if (value is! bool) {
        throw FormatException(
          'Malformed $sourceName: rule "${entry.key}" must be a boolean.',
        );
      }
      result[entry.key] = value;
    }
    return result;
  }

  static bool isEnabled({required String rule}) => readRules()[rule] ?? true;

  static bool checkRulesBase({required String ref, String? path}) {
    final rulesPath = path ?? filePath('lint_rules.json');
    final listing = Process.runSync('git', [
      'ls-tree',
      '--end-of-options',
      ref,
      '--',
      rulesPath,
    ]);
    if (listing.exitCode != 0) {
      stderr.writeln('Cannot inspect lint rules at $ref: ${listing.stderr}');
      return false;
    }
    if ((listing.stdout as String).isEmpty) {
      return true;
    }
    final result = Process.runSync('git', [
      'show',
      '--end-of-options',
      '$ref:$rulesPath',
      '--',
    ]);
    if (result.exitCode != 0) {
      stderr.writeln('Cannot read lint rules at $ref: ${result.stderr}');
      return false;
    }
    final previous = parseRules(
      source: result.stdout as String,
      sourceName: '$ref:$rulesPath',
    );
    final current = readRules(path: rulesPath);
    var accepted = true;
    for (final rule in {...previous.keys, ...current.keys}) {
      if ((previous[rule] ?? true) && !(current[rule] ?? true)) {
        stderr.writeln('Lint rule "$rule" was disabled compared to $ref.');
        accepted = false;
      }
    }
    return accepted;
  }
}
