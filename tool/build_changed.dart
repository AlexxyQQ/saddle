import 'dart:convert';
import 'dart:io';

import 'package:cryptography/dart.dart';

Future<void> main(List<String> args) => ChangedBuild.run(args: args);

abstract final class ChangedBuild {
  static const stampPath = '.dart_tool/template_build_inputs.json';
  static const graphPath = '.dart_tool/build/asset_graph.json';
  static const localeKeysPath = 'lib/config/constants/gen/locale_keys.g.dart';
  static const configFiles = [
    '.fvmrc',
    'build.yaml',
    'pubspec.yaml',
    'pubspec.lock',
  ];
  static const directories = [
    'lib',
    'test',
    'tool',
    'assets',
    'bin',
    'example',
    'web',
    'integration_test',
  ];
  static const outputSuffixes = [
    '.g.dart',
    '.freezed.dart',
    '.gr.dart',
    '.config.dart',
    '.mocks.dart',
  ];

  static Future<void> run({required List<String> args}) async {
    final dryRun = args.length == 1 && args.single == '--dry-run';
    if (args.isNotEmpty && !dryRun) {
      stderr.writeln('Usage: dart run tool/build_changed.dart [--dry-run]');
      exitCode = 64;
      return;
    }
    if (!File('pubspec.yaml').existsSync() || !Directory('lib').existsSync()) {
      stderr.writeln(
        'Run changed code generation from the Flutter project root.',
      );
      exitCode = 64;
      return;
    }

    Directory('.dart_tool').createSync();
    final lock = File(
      '.dart_tool/template_codegen.lock',
    ).openSync(mode: FileMode.append);
    try {
      lock.lockSync(FileLock.blockingExclusive);
      final stamp = File(stampPath);
      final previous = readStamp(file: stamp);
      final current = await snapshot();
      final oldInputs = previous?.inputs ?? const <String, String>{};
      final paths = {...oldInputs.keys, ...current.inputs.keys}.toList()
        ..sort();
      final changed = paths
          .where((path) => oldInputs[path] != current.inputs[path])
          .toList();
      final missing = (previous?.outputs ?? const <String>[])
          .where((path) => !File(path).existsSync())
          .toList();
      final cold = previous == null || !File(graphPath).existsSync();
      final translationsExist = Directory('assets/translations').existsSync();
      final localeKeysMissing =
          translationsExist && !File(localeKeysPath).existsSync();
      final translationChanged = changed.any(
        (path) => path.startsWith('assets/translations/'),
      );
      final needsLocaleKeys =
          translationsExist &&
          (cold || translationChanged || localeKeysMissing);
      final needsBuildRunner =
          cold ||
          changed.any(
            (path) =>
                !path.startsWith('assets/translations/') ||
                !oldInputs.containsKey(path) ||
                !current.inputs.containsKey(path),
          ) ||
          missing.any((path) => path != localeKeysPath);
      if (!needsBuildRunner && !needsLocaleKeys) {
        stdout.writeln('No code generation inputs changed.');
        return;
      }
      if (cold) {
        stdout.writeln(
          'No verified Build Runner checkpoint. Checking the build graph.',
        );
      }
      if (previous != null) {
        for (final path in changed) {
          stdout.writeln('Changed: $path');
        }
      }
      for (final path in missing) {
        stdout.writeln('Missing generated output: $path');
      }
      if (localeKeysMissing && !missing.contains(localeKeysPath)) {
        stdout.writeln('Missing generated output: $localeKeysPath');
      }
      if (dryRun) {
        if (needsBuildRunner) {
          stdout.writeln(
            'Would run the dependency-aware incremental Build Runner build.',
          );
        }
        if (needsLocaleKeys) {
          stdout.writeln(
            'Would run easy_localization:generate and format lib/config/constants/gen.',
          );
        }
        return;
      }

      if (needsBuildRunner) {
        final process = await Process.start(Platform.resolvedExecutable, [
          'run',
          'build_runner',
          'build',
        ], mode: ProcessStartMode.inheritStdio);
        exitCode = await process.exitCode;
        if (exitCode != 0) {
          return;
        }
      }
      if (needsLocaleKeys) {
        final keysArgs = <String>[
          'run',
          'easy_localization:generate',
          '-S',
          'assets/translations',
          if (File('assets/translations/en-GB.json').existsSync()) ...[
            '-s',
            'en-GB.json',
          ],
          '-f',
          'keys',
          '-O',
          'lib/config/constants/gen',
          '-o',
          'locale_keys.g.dart',
        ];
        final keys = await Process.start(
          Platform.resolvedExecutable,
          keysArgs,
          mode: ProcessStartMode.inheritStdio,
        );
        exitCode = await keys.exitCode;
        if (exitCode != 0) {
          return;
        }
        final format = await Process.start(Platform.resolvedExecutable, [
          'format',
          'lib/config/constants/gen',
        ], mode: ProcessStartMode.inheritStdio);
        exitCode = await format.exitCode;
        if (exitCode != 0) {
          return;
        }
      }

      final finished = await snapshot();
      if (jsonEncode(current.inputs) != jsonEncode(finished.inputs)) {
        stdout.writeln(
          'Inputs changed during the build. A later run will check them again.',
        );
        return;
      }
      stamp.writeAsStringSync(
        jsonEncode({'inputs': finished.inputs, 'outputs': finished.outputs}),
      );
    } finally {
      lock.closeSync();
    }
  }

  static ({Map<String, String> inputs, List<String> outputs})? readStamp({
    required File file,
  }) {
    if (!file.existsSync()) {
      return null;
    }
    try {
      final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
      return (
        inputs: (json['inputs'] as Map<String, dynamic>).cast<String, String>(),
        outputs: (json['outputs'] as List<dynamic>).cast<String>(),
      );
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  static Future<({Map<String, String> inputs, List<String> outputs})>
  snapshot() async {
    final files = [
      for (final path in configFiles)
        if (File(path).existsSync()) path,
      for (final name in directories)
        if (Directory(name).existsSync())
          for (final file in Directory(
            name,
          ).listSync(recursive: true, followLinks: false).whereType<File>())
            file.path.replaceAll('\\', '/'),
    ]..sort();

    final inputs = <String, String>{};
    final outputs = <String>[];
    for (final path in files) {
      if (_isIgnoredInput(path)) {
        continue;
      }
      if (path.startsWith('lib/config/constants/gen/')) {
        if (path.endsWith('.gen.dart') || path == localeKeysPath) {
          outputs.add(path);
        }
        continue;
      }
      if (!path.startsWith('assets/') && outputSuffixes.any(path.endsWith)) {
        outputs.add(path);
        continue;
      }
      final hash = const DartSha256().newHashSink();
      await for (final chunk in File(path).openRead()) {
        hash.add(chunk);
      }
      hash.close();
      inputs[path] = base64.encode(hash.hashBytes);
    }
    return (inputs: inputs, outputs: outputs);
  }

  static bool _isIgnoredInput(String path) {
    final name = path.split('/').last;
    return path.endsWith('.md') ||
        name.endsWith('baseline.json') ||
        name == 'lint_rules.json' ||
        name == '.DS_Store';
  }
}
