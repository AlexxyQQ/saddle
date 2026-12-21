import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'comment_lint.dart';
import 'lint_config.dart';

void main(List<String> args) => RuleLint.run(args: args);

final class RuleLint extends RecursiveAstVisitor<void> {
  RuleLint({required this.path, required this.report});

  static String get baselinePath => LintConfig.filePath('rule_baseline.json');
  static const rules = {
    'no_globals',
    'enum_directory',
    'bloc_event_file',
    'domain_boundary',
    'data_boundary',
    'presentation_boundary',
    'named_dependencies',
    'named_action_parameters',
    'ui_context',
    'app_theme',
    'widget_barrel',
    'private_widget_helpers',
    'freezed_values',
    'one_type_per_file',
  };
  static final dependencyType = RegExp(
    r'(Repository|UseCase|DataSource|Service|Store|Client|Interceptor|Bloc|Cubit|Gateway)(Impl)?\??$',
  );

  final String path;
  final void Function(AstNode, String, String, String) report;

  bool get inPresentation =>
      path.contains('/presentation/') || path.startsWith('lib/app/');

  bool get inThemeRoot =>
      path.startsWith('lib/app/theme/') ||
      path.startsWith('lib/core/presentation/design/theme/') ||
      path.startsWith('lib/core/presentation/design/tokens/');

  static void run({required List<String> args}) {
    final showInventory = args.length == 1 && args.single == '--inventory';
    final prune = args.length == 1 && args.single == '--prune';
    final selected = args.length == 2 && args.first == '--rule'
        ? args.last
        : null;
    final base = args.length == 2 && args.first == '--base' ? args.last : null;
    if ((args.isNotEmpty &&
            !showInventory &&
            !prune &&
            selected == null &&
            base == null) ||
        (selected != null && !rules.contains(selected))) {
      stderr.writeln(
        'Usage: dart run tool/rule_lint.dart [--rule ID|--base REF|--prune]',
      );
      exitCode = 64;
      return;
    }

    final enabled = {
      for (final rule in rules)
        if (LintConfig.isEnabled(rule: rule)) rule,
    };
    if (selected != null && !enabled.contains(selected)) {
      stdout.writeln('Rule disabled: $selected.');
      return;
    }
    final baseline = File(baselinePath);
    final saved = showInventory
        ? <String, int>{}
        : CommentLint.readBaseline(source: baseline.readAsStringSync());
    if (base != null &&
        !CommentLint.checkBase(ref: base, saved: saved, path: baselinePath)) {
      exitCode = 1;
      return;
    }

    final found = <String, int>{};
    var failures = 0;
    final paths = [
      for (final file in Directory(
        'lib',
      ).listSync(recursive: true, followLinks: false).whereType<File>())
        file.path.replaceAll('\\', '/'),
    ]..sort();

    for (final path in paths.where(CommentLint.isSourcePath)) {
      final result = parseString(
        content: File(path).readAsStringSync(),
        path: path,
      );
      result.unit.accept(
        RuleLint(
          path: path,
          report: (node, rule, subject, message) {
            if (!enabled.contains(rule) ||
                (selected != null && rule != selected)) {
              return;
            }
            final key = '$rule\n$path\n$subject';
            final count = found.update(
              key,
              (value) => value + 1,
              ifAbsent: () => 1,
            );
            if (!showInventory && count > (saved[key] ?? 0)) {
              final location = result.lineInfo.getLocation(node.offset);
              stderr.writeln('$path:${location.lineNumber}: [$rule] $message');
              failures++;
            }
          },
        ),
      );
    }

    if (showInventory) {
      stdout.add(
        utf8.encode('${const JsonEncoder.withIndent('  ').convert(found)}\n'),
      );
      return;
    }
    if (failures != 0) {
      exitCode = 1;
      return;
    }
    final remaining = {
      for (final entry in saved.entries)
        if (!enabled.contains(entry.key.split('\n').first))
          entry.key: entry.value,
      ...found,
    };
    if (prune) {
      baseline.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(remaining)}\n',
      );
    } else if (selected == null &&
        saved.entries.any(
          (entry) =>
              File(entry.key.split('\n')[1]).existsSync() &&
              remaining[entry.key] != entry.value,
        )) {
      stderr.writeln(
        'Run dart run tool/rule_lint.dart --prune to retire removed allowances.',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln('Rule lint passed (${selected ?? enabled.join(', ')}).');
  }

  @override
  void visitCompilationUnit(CompilationUnit node) {
    final types = node.declarations
        .whereType<NamedCompilationUnitMember>()
        .where(
          (declaration) =>
              declaration is ClassDeclaration ||
              declaration is EnumDeclaration ||
              declaration is ExtensionTypeDeclaration ||
              declaration is MixinDeclaration,
        )
        .toList();
    final grouped =
        path.endsWith('_event.dart') || path.endsWith('_state.dart');
    if (types.length > 1 && !grouped) {
      final owners = types.where(
        (type) =>
            type is! ClassDeclaration ||
            !type.name.lexeme.startsWith('_') ||
            type.extendsClause?.superclass.name.lexeme != 'State',
      );
      for (final type in owners.skip(1)) {
        report(
          type,
          'one_type_per_file',
          type.name.lexeme,
          'Move this type into its own file.',
        );
      }
    }
    super.visitCompilationUnit(node);
  }

  @override
  void visitTopLevelVariableDeclaration(TopLevelVariableDeclaration node) {
    for (final variable in node.variables.variables) {
      report(
        variable,
        'no_globals',
        variable.name.lexeme,
        'Move top-level variables or constants to their owning class or scope.',
      );
    }
    super.visitTopLevelVariableDeclaration(node);
  }

  @override
  void visitFieldDeclaration(FieldDeclaration node) {
    if (node.isStatic && !node.fields.isConst && !node.fields.isFinal) {
      for (final variable in node.fields.variables) {
        report(
          variable,
          'no_globals',
          variable.name.lexeme,
          'Store mutable state on an instance.',
        );
      }
    }
    super.visitFieldDeclaration(node);
  }

  @override
  void visitEnumDeclaration(EnumDeclaration node) {
    final name = node.name.lexeme;
    if (!path.contains('/enums/')) {
      report(
        node,
        'enum_directory',
        name,
        'Declare enums in an enums/ folder.',
      );
    }
    super.visitEnumDeclaration(node);
  }

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    final name = node.name.lexeme;
    final parent = node.extendsClause?.superclass.name.lexeme ?? '';
    if (path.contains('/bloc/') &&
        !path.endsWith('_event.dart') &&
        (name.endsWith('Event') || parent.endsWith('Event'))) {
      report(
        node,
        'bloc_event_file',
        name,
        'Declare event variants in the BLoC event file.',
      );
    }
    final entity =
        path.startsWith('lib/features/') && path.contains('/domain/entities/');
    final model =
        path.startsWith('lib/features/') && path.contains('/data/models/');
    if (entity || model) {
      final freezed = node.metadata.any(
        (annotation) =>
            const {'freezed', 'Freezed'}.contains(annotation.name.name),
      );
      if (!freezed) {
        report(
          node,
          'freezed_values',
          name,
          'Use Freezed for feature entities and models.',
        );
      }
      final fromJson = node.members.whereType<ConstructorDeclaration>().any(
        (constructor) => constructor.name?.lexeme == 'fromJson',
      );
      if (model && !fromJson) {
        report(
          node,
          'freezed_values',
          '$name.fromJson',
          'Use generated JSON for data models.',
        );
      }
      if (entity && fromJson) {
        report(
          node,
          'domain_boundary',
          '$name.fromJson',
          'Keep JSON decoding in data models.',
        );
      }
    }
    if (parent == 'ThemeExtension' && !inThemeRoot) {
      report(
        node,
        'app_theme',
        name,
        'Define theme extensions in lib/app/theme/ or the design system tokens.',
      );
    }
    super.visitClassDeclaration(node);
  }

  @override
  void visitConstructorDeclaration(ConstructorDeclaration node) {
    for (final parameter in node.parameters.parameters) {
      final name = parameter.name?.lexeme;
      final declaration = parameter is DefaultFormalParameter
          ? parameter.parameter
          : parameter;
      final type = switch (declaration) {
        SimpleFormalParameter(:final type) => type,
        FieldFormalParameter(:final type) => type,
        _ => null,
      };
      if (name != null &&
          type != null &&
          dependencyType.hasMatch(type.toSource()) &&
          !parameter.metadata.any(
            (annotation) => annotation.name.name == 'ignoreParam',
          ) &&
          (!parameter.isRequiredNamed || name.startsWith('_'))) {
        report(
          parameter,
          'named_dependencies',
          name,
          'Use a required, named, public parameter for injected collaborators.',
        );
      }
    }
    super.visitConstructorDeclaration(node);
  }

  @override
  void visitNamedType(NamedType node) {
    final inStateManagement =
        path.contains('/bloc/') || path.contains('/cubit/');
    if (node.name.lexeme == 'BuildContext' &&
        (!inPresentation || inStateManagement)) {
      report(
        node,
        'ui_context',
        'BuildContext',
        'Keep BuildContext in UI code and out of BLoCs and cubits.',
      );
    }
    super.visitNamedType(node);
  }

  @override
  void visitMethodDeclaration(MethodDeclaration node) {
    final method = node.name.lexeme;
    final isAction =
        path.contains('/domain/usecases/') ||
        path.contains('/domain/repositories/') ||
        path.contains('/data/data_sources/');
    if (isAction && !method.startsWith('_')) {
      final parameters =
          node.parameters?.parameters ?? const <FormalParameter>[];
      for (final parameter in parameters) {
        if (!parameter.isRequiredNamed) {
          final name = parameter.name?.lexeme ?? parameter.toSource();
          report(
            parameter,
            'named_action_parameters',
            '$method.$name',
            'Use required named parameters on the feature action.',
          );
        }
      }
    }
    if (path.contains('/views/') && node.name.lexeme.startsWith('_')) {
      final owner = node.parent;
      final ownedControls = <String>{};
      if (owner is ClassDeclaration) {
        for (final field in owner.members.whereType<FieldDeclaration>()) {
          for (final variable in field.fields.variables) {
            final type = field.fields.type?.toSource();
            final initializer = variable.initializer?.toSource();
            if (RegExp(
              r'(?:Controller|FocusNode)\b',
            ).hasMatch(type ?? initializer ?? '')) {
              ownedControls.add(variable.name.lexeme);
            }
          }
        }
      }
      final uiReferences = {
        'context',
        'BuildContext',
        'widget',
        'mounted',
        'setState',
        ...ownedControls,
      };
      var usesUi = false;
      for (var token = node.beginToken; token.offset <= node.endToken.offset;) {
        if (uiReferences.contains(token.lexeme)) {
          usesUi = true;
          break;
        }
        final next = token.next;
        if (token == node.endToken || next == null) {
          break;
        }
        token = next;
      }
      if (!usesUi) {
        report(
          node,
          'private_widget_helpers',
          node.name.lexeme,
          'Move context-free widget logic to its owning type.',
        );
      }
    }
    super.visitMethodDeclaration(node);
  }

  @override
  void visitMethodInvocation(MethodInvocation node) {
    final name = node.methodName.name;
    final target = node.target?.toSource();
    if (inPresentation &&
        !inThemeRoot &&
        ((target == null && const {'ThemeData', 'Theme'}.contains(name)) ||
            target == 'ThemeData')) {
      report(
        node,
        'app_theme',
        target ?? name,
        'Define theme data at the app root.',
      );
    }
    super.visitMethodInvocation(node);
  }

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    final name = node.constructorName.type.name.lexeme;
    if (inPresentation &&
        !inThemeRoot &&
        const {'ThemeData', 'Theme'}.contains(name)) {
      report(node, 'app_theme', name, 'Define theme data at the app root.');
    }
    super.visitInstanceCreationExpression(node);
  }

  @override
  void visitImportDirective(ImportDirective node) {
    checkUri(node: node, value: node.uri.stringValue);
    for (final configuration in node.configurations) {
      checkUri(node: node, value: configuration.uri.stringValue);
    }
    super.visitImportDirective(node);
  }

  @override
  void visitExportDirective(ExportDirective node) {
    checkUri(node: node, value: node.uri.stringValue);
    for (final configuration in node.configurations) {
      checkUri(node: node, value: configuration.uri.stringValue);
    }
    super.visitExportDirective(node);
  }

  void checkUri({required NamespaceDirective node, required String? value}) {
    if (value == null) {
      return;
    }
    final uri = Uri.parse(value);
    final package = uri.scheme == 'package' ? uri.pathSegments.first : null;
    final relative = !uri.hasScheme;
    final resolved = relative ? Uri.parse(path).resolve(value).path : uri.path;
    if (path.contains('/domain/') &&
        ((relative &&
                (resolved.contains('/data/') ||
                    resolved.contains('/presentation/'))) ||
            (package != null &&
                !const {
                  'equatable',
                  'fpdart',
                  'freezed_annotation',
                  'injectable',
                  'meta',
                }.contains(package)))) {
      report(
        node,
        'domain_boundary',
        value,
        'Keep domain dependencies pure Dart and inward-facing.',
      );
    }
    if (path.contains('/data/') &&
        (resolved.contains('/presentation/') ||
            const {
              'flutter/material.dart',
              'flutter/widgets.dart',
            }.contains(resolved))) {
      report(
        node,
        'data_boundary',
        value,
        'Keep UI dependencies out of the data layer.',
      );
    }
    if (path.startsWith('lib/features/') &&
        inPresentation &&
        (resolved.contains('/features/') || resolved.contains('features/')) &&
        (resolved.contains('/data/') ||
            resolved.contains('/domain/repositories/'))) {
      report(
        node,
        'presentation_boundary',
        value,
        'Call domain use cases from presentation.',
      );
    }
    if (node is ImportDirective &&
        path.contains('/views/') &&
        !path.contains('/views/widgets/') &&
        resolved.contains('/views/widgets/') &&
        !resolved.endsWith('_exports.dart')) {
      report(node, 'widget_barrel', value, 'Import the scoped widget barrel.');
    }
  }
}
