import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/token.dart';

import 'lint_config.dart';

void main(List<String> args) => CommentLint.run(args: args);

abstract final class CommentLint {
  static String get baselinePath =>
      LintConfig.filePath('comment_baseline.json');
  static const roots = [
    'lib',
    'test',
    'tool',
    'bricks/project_brick/hooks',
    'bricks/feature_brick/hooks',
    'bricks/feature_brick/__brick__',
  ];

  static final directive = RegExp(
    r'^//\s*(?:brick:(?:(?:if|unless) [a-z_]\w*|end|repo-only)|'
    r'ignore(?:_for_file)?:\s*[a-z_]\w*(?:,\s*[a-z_]\w*)*|'
    r'ignore(?:_for_file)?:\s*type=lint|'
    r'dart format (?:off|on)|'
    r'coverage:ignore-(?:file|line|start|end)|'
    r'@dart\s*=\s*\d+\.\d+)$',
  );

  static void run({required List<String> args}) {
    final mode = args.isEmpty ? '' : args.first;
    final valid = mode == '--base'
        ? args.length == 2
        : args.length <= 1 &&
              const ['', '--inventory', '--prune'].contains(mode);
    if (!valid) {
      stderr.writeln(
        'Usage: dart run tool/comment_lint.dart [--inventory|--prune|--base REF]',
      );
      exitCode = 64;
      return;
    }
    if (!File('pubspec.yaml').existsSync() || !Directory('lib').existsSync()) {
      stderr.writeln('Run the comment lint from the Flutter project root.');
      exitCode = 64;
      return;
    }

    final bool enabled;
    try {
      if (mode == '--base' && !LintConfig.checkRulesBase(ref: args[1])) {
        exitCode = 1;
        return;
      }
      enabled = LintConfig.isEnabled(rule: 'comments');
    } on FormatException catch (error) {
      stderr.writeln(error.message);
      exitCode = 1;
      return;
    }

    if ((mode.isEmpty || mode == '--base') && !enabled) {
      stdout.writeln('Comment lint is disabled.');
      return;
    }
    final comments = scan();
    if (mode == '--inventory') {
      stdout.add(
        utf8.encode(
          '${const JsonEncoder.withIndent('  ').convert(comments)}\n',
        ),
      );
      return;
    }

    final baseline = File(baselinePath);
    final saved = readBaseline(source: baseline.readAsStringSync());
    if (mode == '--base' && !checkBase(ref: args[1], saved: saved)) {
      exitCode = 1;
      return;
    }
    final current = <String, int>{};
    var violations = 0;

    for (final comment in comments) {
      if (comment['directive'] == true) {
        continue;
      }
      final key = "${comment['path']}\n${comment['text']}";
      final count = current.update(
        key,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
      if (count > (saved[key] ?? 0)) {
        stderr.writeln(
          "${comment['path']}:${comment['line']}: new comment. "
          'Remove it or record the decision in docs/adr/.',
        );
        violations++;
      }
    }
    if (violations != 0) {
      exitCode = 1;
      return;
    }
    final remaining = current.values.fold<int>(0, (sum, count) => sum + count);
    final recorded = saved.values.fold<int>(0, (sum, count) => sum + count);
    if (mode == '--prune') {
      baseline.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(current)}\n',
      );
    } else if (remaining != recorded) {
      stderr.writeln(
        'Run dart run tool/comment_lint.dart --prune to retire removed allowances.',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln(
      'Comment lint passed ($remaining grandfathered comment tokens).',
    );
  }

  static Map<String, int> readBaseline({required String source}) {
    final values = (jsonDecode(source) as Map<String, dynamic>)
        .cast<String, int>();
    if (values.values.any((count) => count <= 0)) {
      throw const FormatException(
        'Baseline occurrence counts must be positive.',
      );
    }
    return values;
  }

  static bool checkBase({
    required String ref,
    required Map<String, int> saved,
    String? path,
    String label = 'comment baseline',
  }) {
    path ??= baselinePath;
    final listing = Process.runSync('git', [
      'ls-tree',
      '--end-of-options',
      ref,
      '--',
      path,
    ]);
    if (listing.exitCode != 0) {
      stderr.writeln('Cannot inspect $label at $ref: ${listing.stderr}');
      return false;
    }
    if ((listing.stdout as String).isEmpty) {
      return true;
    }

    final result = Process.runSync('git', [
      'show',
      '--end-of-options',
      '$ref:$path',
      '--',
    ]);
    if (result.exitCode != 0) {
      stderr.writeln('Cannot read $label at $ref: ${result.stderr}');
      return false;
    }
    final previous = readBaseline(source: result.stdout as String);
    var accepted = true;
    final title = '${label[0].toUpperCase()}${label.substring(1)}';
    for (final entry in saved.entries) {
      if (entry.value > (previous[entry.key] ?? 0)) {
        stderr.writeln('$title grew for ${entry.key.split('\n').first}.');
        accepted = false;
      }
    }
    return accepted;
  }

  static List<Map<String, Object>> scan() {
    final paths = [
      for (final root in roots)
        if (Directory(root).existsSync())
          for (final file in Directory(
            root,
          ).listSync(recursive: true, followLinks: false).whereType<File>())
            if (isSource(path: file.path.replaceAll('\\', '/')))
              file.path.replaceAll('\\', '/'),
    ]..sort();
    final comments = <Map<String, Object>>[];
    for (final path in paths) {
      final content = File(path).readAsStringSync();
      final unit = parseString(
        content: content,
        path: path,
        throwIfDiagnostics: false,
      );
      final seen = <int>{};
      for (
        Token? token = unit.unit.beginToken;
        token != null;
        token = token.next
      ) {
        for (
          Token? comment = token.precedingComments;
          comment != null;
          comment = comment.next
        ) {
          if (!seen.add(comment.offset)) {
            continue;
          }
          comments.add({
            'path': path,
            'line': unit.lineInfo.getLocation(comment.offset).lineNumber,
            'offset': comment.offset,
            'end': comment.end,
            'text': comment.lexeme.replaceAll('\r\n', '\n').trimRight(),
            'directive': directive.hasMatch(comment.lexeme.trimRight()),
          });
        }
        if (token.isEof) {
          break;
        }
      }
    }
    return comments;
  }

  static bool isSourcePath(String path) => isSource(path: path);

  static bool isSource({required String path}) {
    if (path == 'lib/config/firebase/firebase_options.dart' ||
        path.startsWith('lib/config/constants/gen/') ||
        const [
          '.g.dart',
          '.gr.dart',
          '.freezed.dart',
          '.config.dart',
          '.mocks.dart',
        ].any(path.endsWith)) {
      return false;
    }
    return path.endsWith('.dart') ||
        path.endsWith('.dart.example') ||
        (path.startsWith('bricks/feature_brick/__brick__/') &&
            path.endsWith('}}}'));
  }
}
