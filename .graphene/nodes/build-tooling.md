---
type: subsystem
summary: rps scripts, codegen, custom lints, Maestro flows, flavors via env json, tests layout.
entry_points:
  - rps.yaml
  - tool/rule_lint.dart
  - tool/comment_lint.dart
  - tool/build_changed.dart
  - RULES.md
  - FOLDER_STRUCTURE.md
  - docs/FLAVORS.md
  - docs/MAESTRO.md
covers:
  - rps.yaml
  - tool/**
  - scripts/**
  - .maestro/**
  - env/**
  - test/**
  - pubspec.yaml
  - analysis_options.yaml
  - docs/*.md
  - RULES.md
  - FOLDER_STRUCTURE.md
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: app-shell type: related_to reason: rps gen produces DI, routes, freezed, drift and LocaleKeys
---

- rps gen runs build_runner then easy_localization key generation; generated files are git-ignored. Lints: tool/rule_lint.dart and tool/comment_lint.dart with baselines. Flavors read env/<flavor>.json through --dart-define-from-file. Tests mirror lib/ under test/unit and test/widget; DB tests use NativeDatabase.memory(). <!-- id:b7cf -->
