---
type: subsystem
summary: Saddle tokens, motion and 40 shared components, plus modal service and gallery.
entry_points:
  - lib/core/presentation/design/design.dart
  - lib/core/presentation/design/tokens/
  - lib/core/presentation/design/components/
  - lib/core/presentation/modals/modal_service.dart
  - docs/design/TOKENS.md
  - docs/adr/0008-design-system.md
covers:
  - lib/core/presentation/**
  - lib/app/theme/**
last_commit: 666239923e135751b7ed55783e5e24c359b503f8
edges:
  - to: app-shell type: related_to reason: app_theme delegates to saddle_theme_data
---

- The system lives in core/presentation/design, not app/theme, because core cannot import app. tool/rule_lint.dart treats design/tokens and design/theme as theme roots. Onboarding forces dark tokens through app/theme/onboarding_dark_theme.dart. <!-- id:2fac -->
