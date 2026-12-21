# Saddle design tokens

Source: `lib/core/presentation/design/tokens/` (barrel `tokens.dart`), theme: `lib/core/presentation/design/theme/saddle_theme_data.dart`.
Read tokens with `SaddleColors.of(context)`, `SaddleType.of(context)`, `SaddleMaterials.of(context)`.
`SaddleSpacing` / `SaddleRadii` are const classes.

## Colour roles (`SaddleColors`)
| Role | Use |
|---|---|
| `canvas` | Scaffold background |
| `surface` | Default card/panel |
| `surfaceRaised` | Sheets, dialogs, tiles above a card |
| `surfaceSunken` | Wells: inputs, tracks, inner stat tiles |
| `stroke` / `strokeStrong` | Hairlines, card outline / outlined buttons, selected |
| `ink`, `inkSecondary`, `inkTertiary` | Primary, supporting, muted text/icons |
| `accent`, `onAccent`, `accentSoft` | Brand cyan, content on solid accent, tinted container |
| `warning`/`success`/`danger` (+`on*`, `*Soft`) | Status, same pattern as accent |
| `glassFill`, `glassBorder` | Translucent chrome with `BackdropFilter` |
| `scrim`, `glow` | Modal barrier base (x `scrimOpacity`), accent shadow colour |

## Contrast (WCAG, measured)
| Pair | Dark | Light |
|---|---|---|
| ink on canvas / surface / raised / sunken | 18.6 / 17.0 / 15.2 / 17.9 | 17.2 / 18.7 / 18.7 / 15.9 |
| inkSecondary on surface / raised | 8.4 / 7.5 | 7.6 / 7.6 |
| inkTertiary on surface (large/caption only) | 5.2 | 4.8 |
| accent text on surface / raised | 8.3 / 7.4 | 5.9 / 5.9 |
| accent on accentSoft over surface | 6.2 | 5.1 |
| onAccent on accent | 8.7 | 5.9 |
| warning / success / danger on surface | 9.7 / 7.8 / 5.9 | 5.0 / 5.0 / 5.6 |

Caveat: light warning/success on `surfaceSunken` is 4.3 (use on surface/canvas for text, or pair with an icon). Light inkTertiary on sunken is 4.1: placeholders only.

## Typography (`SaddleType`, no colour baked in)
| Role | Font | Size/Line | Tracking | Weight |
|---|---|---|---|---|
| displayXL | Mono tabular | 60/64 | -2.4 | 700 |
| display | Sans | 40/44 | -1.0 | 800 |
| title1 | Sans | 30/36 | -0.7 | 700 |
| title2 | Sans | 22/28 | -0.4 | 700 |
| headline | Sans | 17/24 | -0.2 | 650 |
| body / bodyStrong | Sans | 15/22 | 0 | 400 / 600 |
| callout | Sans | 14/20 | 0 | 500 |
| footnote | Sans | 13/18 | +0.05 | 400 |
| caption | Sans | 12/16 | +0.1 | 500 |
| overline | Sans | 11/14 | +1.0 | 700 (uppercase the string) |
| numeric / numericLarge | Mono tabular | 15/20, 28/32 | -0.1, -0.8 | 500, 600 |

Apply colour at the use site: `t.body.copyWith(color: c.inkSecondary)`. The TextTheme applies `ink` by default.

## Spacing and radii
4-pt scale: xxs 2, xs 4, sm 8, md 12, lg 16, xl 20, xxl 24, xxxl 32, huge 48. Screen gutter 16, card padding 16, section gap 24, min touch target 48.
Radii: xs 8 (chips/tooltips), sm 12, md 16 (inputs, list tiles), lg 22 (cards), xl 28 (sheets, dialogs), pill (buttons, nav indicator).
Use `SaddleRadii.shape(r)` (RoundedSuperellipseBorder, continuous corners) for `shape:` params; `BorderRadius` consts for `ClipRRect`/`BoxDecoration`.

## Materials (`SaddleMaterials`)
`shadowNone/Low/Mid/High`, `accentGlow` (primary/live elements only), blur sigmas `blurThin 8 / blurRegular 20 / blurThick 36`, `scrimOpacity`.
Dark separates by tone first, shadow second; light relies on soft shadows.

## Interaction
`NoSplash` plus pressed-state tint overlay: instant feedback on pointer-down, no ripple.

## Do / Don't
- Do pick roles by intent; do use `surfaceSunken` for inputs/tracks; do use mono tabular for any changing number.
- Do keep targets at least 48dp and 8dp apart.
- Don't hard-code hex values or `Colors.*` in widgets; don't use `accent` as a fill with `ink` text (use `onAccent`).
- Don't use `inkTertiary` for essential text; don't stack glow on more than one element per screen.
