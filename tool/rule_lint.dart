import 'dart:convert';
import 'dart:io';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';

import 'comment_lint.dart';
import 'lint_config.dart';

void main(List<String> args) => RuleLint.run(args: args);

final class RuleLint extends RecursiveAstVisitor<void> {
  RuleLint({
    required this.path,
    required this.report,
    this.classFields = const {},
    this.classSupers = const {},
    this.classCtorParams = const {},
  });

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
  final Map<String, Map<String, String>> classFields;
  final Map<String, String> classSupers;
  final Map<
    String,
    Map<String, ({Map<String, String> named, List<String?> positional})>
  >
  classCtorParams;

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

    if (!File('pubspec.yaml').existsSync() || !Directory('lib').existsSync()) {
      stderr.writeln('Run the rule lint from the Flutter project root.');
      exitCode = 64;
      return;
    }

    final Set<String> enabled;
    try {
      if (base != null && !LintConfig.checkRulesBase(ref: base)) {
        exitCode = 1;
        return;
      }
      enabled = {
        for (final rule in rules)
          if (LintConfig.isEnabled(rule: rule)) rule,
      };
    } on FormatException catch (error) {
      stderr.writeln(error.message);
      exitCode = 1;
      return;
    }
    if (selected != null && !enabled.contains(selected)) {
      stdout.writeln('Rule disabled: $selected.');
      return;
    }
    final baseline = File(baselinePath);
    final saved = showInventory
        ? <String, int>{}
        : CommentLint.readBaseline(source: baseline.readAsStringSync());
    if (base != null &&
        !CommentLint.checkBase(
          ref: base,
          saved: saved,
          path: baselinePath,
          label: 'rule baseline',
        )) {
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

    final parsed = [
      for (final path in paths.where(CommentLint.isSourcePath))
        (
          path: path,
          result: parseString(
            content: File(path).readAsStringSync(),
            path: path,
            throwIfDiagnostics: false,
          ),
        ),
    ];

    final classFields = <String, Map<String, String>>{};
    final classSupers = <String, String>{};
    final classCtorParams =
        <
          String,
          Map<String, ({Map<String, String> named, List<String?> positional})>
        >{};

    for (final entry in parsed) {
      for (final declaration
          in entry.result.unit.declarations.whereType<ClassDeclaration>()) {
        final className = declaration.name.lexeme;
        final superName = declaration.extendsClause?.superclass.name.lexeme;
        if (superName != null) {
          classSupers[className] = superName;
        }
        final fields = classFields.putIfAbsent(className, () => {});
        for (final field in declaration.members.whereType<FieldDeclaration>()) {
          final type = field.fields.type?.toSource();
          if (type == null) {
            continue;
          }
          for (final variable in field.fields.variables) {
            fields[variable.name.lexeme] = type;
          }
        }
      }
    }

    for (final entry in parsed) {
      for (final declaration
          in entry.result.unit.declarations.whereType<ClassDeclaration>()) {
        final className = declaration.name.lexeme;
        final ctors = classCtorParams.putIfAbsent(className, () => {});
        for (final ctor
            in declaration.members.whereType<ConstructorDeclaration>()) {
          final named = <String, String>{};
          final positional = <String?>[];
          for (final param in ctor.parameters.parameters) {
            final paramName = param.name?.lexeme;
            final paramDeclaration = param is DefaultFormalParameter
                ? param.parameter
                : param;
            final explicitType = _parameterType(paramDeclaration);
            final resolvedType =
                explicitType ??
                (paramDeclaration is FieldFormalParameter && paramName != null
                    ? (classFields[className] ?? const {})[paramName]
                    : null);
            if (param.isNamed && paramName != null && resolvedType != null) {
              named[paramName] = resolvedType;
            } else if (!param.isNamed) {
              positional.add(resolvedType);
            }
          }
          ctors[ctor.name?.lexeme ?? ''] = (
            named: named,
            positional: positional,
          );
        }
      }
    }

    for (final entry in parsed) {
      final path = entry.path;
      final result = entry.result;
      result.unit.accept(
        RuleLint(
          path: path,
          classFields: classFields,
          classSupers: classSupers,
          classCtorParams: classCtorParams,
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
        saved.entries.any((entry) => remaining[entry.key] != entry.value)) {
      stderr.writeln(
        'Run dart run tool/rule_lint.dart --prune to retire removed allowances.',
      );
      exitCode = 1;
      return;
    }
    stdout.writeln('Rule lint passed (${selected ?? enabled.join(', ')}).');
  }

  static String? _parameterType(FormalParameter parameter) =>
      switch (parameter) {
        SimpleFormalParameter(:final type) => type?.toSource(),
        FieldFormalParameter(:final type) => type?.toSource(),
        SuperFormalParameter(:final type) => type?.toSource(),
        _ => null,
      };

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
    final owner = node.parent;
    final className = owner is ClassDeclaration ? owner.name.lexeme : null;
    final superCall = node.initializers
        .whereType<SuperConstructorInvocation>()
        .firstOrNull;
    final superCtorName = superCall?.constructorName?.name ?? '';
    var positionalIndex = 0;
    for (final parameter in node.parameters.parameters) {
      final name = parameter.name?.lexeme;
      final currentPositional = parameter.isNamed ? null : positionalIndex++;
      final declaration = parameter is DefaultFormalParameter
          ? parameter.parameter
          : parameter;
      final explicitType = _parameterType(declaration);
      final type =
          explicitType ??
          switch (declaration) {
            FieldFormalParameter() =>
              name != null && className != null
                  ? (classFields[className] ?? const {})[name]
                  : null,
            SuperFormalParameter() =>
              name != null && className != null
                  ? _resolveSuperParamType(
                      className: className,
                      ctorName: superCtorName,
                      paramName: name,
                      isNamed: parameter.isNamed,
                      positionalIndex: currentPositional,
                    )
                  : null,
            _ => null,
          };
      if (name != null &&
          type != null &&
          dependencyType.hasMatch(type) &&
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

  String? _resolveSuperParamType({
    required String className,
    required String ctorName,
    required String paramName,
    required bool isNamed,
    required int? positionalIndex,
  }) {
    final visited = <String>{};
    var current = classSupers[className];
    var targetCtor = ctorName;
    while (current != null && visited.add(current)) {
      final ctor = (classCtorParams[current] ?? const {})[targetCtor];
      if (ctor != null) {
        if (isNamed) {
          final match = ctor.named[paramName];
          if (match != null) {
            return match;
          }
        } else if (positionalIndex != null &&
            positionalIndex < ctor.positional.length) {
          final match = ctor.positional[positionalIndex];
          if (match != null) {
            return match;
          }
        }
      }
      final field = (classFields[current] ?? const {})[paramName];
      if (field != null) {
        return field;
      }
      current = classSupers[current];
      targetCtor = '';
    }
    return null;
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
    if (isAction &&
        !method.startsWith('_') &&
        !node.isOperator &&
        !node.isSetter) {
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
    final uri = Uri.tryParse(value);
    if (uri == null) {
      return;
    }
    final package = uri.scheme == 'package' && uri.pathSegments.isNotEmpty
        ? uri.pathSegments.first
        : null;
    final relative = !uri.hasScheme;
    final resolved = relative
        ? (Uri.tryParse(path)?.resolve(value).path ?? value)
        : uri.path;
    if (path.contains('/domain/') &&
        ((relative &&
                (resolved.contains('/data/') ||
                    resolved.contains('/presentation/'))) ||
            (uri.scheme == 'dart' &&
                const {'io', 'ui', 'html'}.contains(uri.path)) ||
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
              'flutter/cupertino.dart',
              'flutter/rendering.dart',
              'material_ui/material_ui.dart',
              'cupertino_ui/cupertino_ui.dart',
            }.contains(resolved) ||
            const {
              'flutter_bloc',
              'auto_route',
              'material_ui',
              'cupertino_ui',
            }.contains(package))) {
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
