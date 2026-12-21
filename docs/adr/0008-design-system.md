# 0008. Saddle design system lives in core/presentation/design

The app's visual system (tokens, motion, components) is shared by every
feature and by `core/presentation/modals`. `core/` must not import `app/`, so
the system cannot live in `lib/app/theme/`. It lives in
`lib/core/presentation/design/` and is imported through
`lib/core/presentation/design/design.dart`.

- `tokens/` holds the `ThemeExtension`s (`SaddleColors`, `SaddleType`,
  `SaddleMaterials`) and const scales (`SaddleSpacing`, `SaddleRadii`).
- `theme/saddle_theme_data.dart` builds the Material 3 `ThemeData` for each
  brightness. `lib/app/theme/app_theme.dart` delegates to it and stays the
  single place `MaterialApp` reads its themes from.
- `motion/` holds springs, `Pressable`, haptics, entrances and page
  transitions. `components/` holds the shared widgets built on both.

`tool/rule_lint.dart` treats `design/tokens/` and `design/theme/` as theme
roots alongside `lib/app/theme/`, so the `app_theme` rule still forbids theme
data and extensions anywhere else. The onboarding flow forces the dark tokens
through `lib/app/theme/onboarding_dark_theme.dart`.

Specs: `docs/design/TOKENS.md` and `docs/design/MOTION.md`.
