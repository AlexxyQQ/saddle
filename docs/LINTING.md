# Linting

Run all checks with `rps lint`. Run one group with
`rps lint:comments` or `rps lint:rules`. To run a single architecture rule,
pass its ID:

```console
dart run tool/rule_lint.dart --rule no_globals
```

Diagnostics include the path, line, and rule ID. Architecture checks scan
handwritten Dart under `lib/`. The comment check also scans handwritten tests,
and tooling. Generated sources are excluded
from both checks. The regular Dart analyzer and existing custom lints still
run separately.

| ID | Checks |
|---|---|
| `comments` | New prose comments. Tooling directives have a narrow allowlist. |
| `no_globals` | Top-level variables and mutable static fields. |
| `enum_directory` | Enum declarations outside `enums/`. |
| `bloc_event_file` | BLoC event base classes and direct event subclasses outside `*_event.dart`. |
| `domain_boundary` | Domain imports that depend on outer layers or packages outside the pure-Dart allowlist. JSON factories in feature entities. |
| `data_boundary` | UI imports from data-layer files. |
| `presentation_boundary` | Feature presentation imports that bypass use cases and access feature data or repositories. |
| `named_dependencies` | Recognizable collaborator types passed to constructors without a required, public named parameter. |
| `named_action_parameters` | Positional or optional parameters on public use-case, repository, and data-source methods. |
| `ui_context` | `BuildContext` type references outside UI code, including references in BLoCs and cubits. |
| `app_theme` | Theme definitions and overrides in widget code outside `lib/app/theme/`. |
| `widget_barrel` | Direct imports of feature widgets from screens and wrappers. |
| `private_widget_helpers` | Private helpers in view files without a reference to widget context, lifecycle state, or an owned controller. |
| `freezed_values` | Feature entities and models without Freezed, and data models without a `fromJson` factory. |
| `one_type_per_file` | Multiple owning types in a source file. BLoC event and state families and a widget's private `State` are allowed. |

The rule checks use Dart syntax. Review behavior that needs context, such as
accessibility, synchronization, whether a class actually needs a helper, and
whether a translation is meaningful. The full [Code Rules](../RULES.md) apply
during review.

## Enable or disable a rule

Edit [tool/lint_rules.json](../tool/lint_rules.json). Set the ID to `false`
to skip it and to `true` to enforce it. An omitted entry defaults to enabled.
A single-rule run respects the same configuration. Keep the configuration in
version control so CI and local runs agree.

The baseline records existing violations. CI compares an existing baseline
with the pull request's base commit and rejects growth. After fixing a
grandfathered violation, shrink the corresponding baseline:

```console
dart run tool/comment_lint.dart --prune
dart run tool/rule_lint.dart --prune
```

Use [delete-comment](../.agents/skills/delete-comment/SKILL.md) for follow-up
comment audits.

## Changed-file generation

Run `rps gen:changed` for Build Runner during local development. The script
fingerprints source files, assets, and build configuration. The first run
establishes a checkpoint. On later runs, unchanged inputs and existing
outputs skip the Build Runner invocation. If inputs change, Build Runner
rebuilds the affected outputs and their dependencies from its asset graph.
For example, an injectable class change can update the shared DI
registration even though that registration is generated from a different
file. A missing graph or output triggers a build.

Run `dart run tool/build_changed.dart --dry-run` to show detected changes
without building. Use `rps gen:keys` after editing translations. Use
`rps gen` for the standard generation workflow, including locale keys.
