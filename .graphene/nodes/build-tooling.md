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

- rps gen runs build_runner then easy_localization key generation (-s en-GB.json + dart format); generated files are git-ignored. Lints: hardened tool/rule_lint.dart (analyzer 8.4.0 compatible; pre-indexed named_dependencies, strict domain/data boundaries, --prune on deleted files, --base rule-disable ratchet via tool/lint_config.dart) and tool/comment_lint.dart; rps check includes dart run custom_lint. build_changed.dart splits build_runner vs locale_keys.g.dart and ignores docs/baselines. scripts/build_and_publish.sh enforces clean/pushed git tree, seeds missing placeholder Firebase config via scripts/firebase_init.sh (Saddle ships without Firebase), and runs codegen. CI workflows live in .github/workflows/{ci,security}.yml (+ dependabot.yml), .gitleaks.toml uses anchored allowlists, and .maestro/flows/ reads ${APP_ID}. Flavors read env/<flavor>.json through --dart-define-from-file. Tests mirror lib/ under test/unit and test/widget; DB tests use NativeDatabase.memory(). <!-- id:b7cf -->
