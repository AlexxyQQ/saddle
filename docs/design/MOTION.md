# Saddle Motion Spec

Code lives in `lib/core/presentation/design/motion/` (import `motion.dart`). Motion makes the app feel physical: it responds on pointer-down, is always interruptible, and carries velocity.

## Principles

1. Respond on pointer-down, continuously, never only on release.
2. Everything interruptible: animate from the current presentation value and carry velocity (`springTo` reads `controller.velocity`).
3. Springs, not tweens, for anything touchable. Tweens (`SaddleMotion` durations/curves) only for cross-fades and colour.
4. Bounce (`bouncy`, `sheet`) only after momentum (flick or drag release). Never for taps, toggles or data.
5. Animate cheap things only: transform and opacity. Wrap continuous painters in `RepaintBoundary`.
6. Never block interaction: delayed or fading content stays hit-testable.
7. Dispose every controller. One controller per animated thing; share via `AnimatedBuilder` + `child`.

## Spring presets (`SaddleSpring`)

Mapping: `stiffness = (2π/response)²`, `mass = 1`, `damping = 4π·ζ/response`.

| Preset | Damping ratio | Response | Use |
|---|---|---|---|
| `smooth` | 1.0 | 0.35 s | Default: value changes, entrances, layout moves |
| `snappy` | 1.0 | 0.25 s | Press feedback, toggles, small controls |
| `gentle` | 1.0 | 0.50 s | Large surfaces, hero panels |
| `move` | 1.0 | 0.40 s | Repositioning elements |
| `sheet` | 0.8 | 0.30 s | Sheets and drawers released with momentum |
| `bouncy` | 0.75 | 0.40 s | Flick/drag release only |

Tolerance: distance 0.001, velocity 0.01.

## Fallback tweens (`SaddleMotion`)

Durations: `instant` 100 ms, `quick` 180 ms, `standard` 280 ms, `emphasized` 420 ms.
Curves: `standardCurve` (easeOutCubic), `emphasizedCurve` `Cubic(0.2, 0, 0, 1)`, `exitCurve` easeIn.
Exits are shorter and simpler than entrances.

## Choreography rules

- One entrance per container: if a panel enters, its content is already there.
- Never stagger high-frequency UI: tabs, rows opened repeatedly, menus.
- Stagger is non-uniform: `EntranceStagger.delays` gives 0 ms then shrinking steps (70 ms, x0.72 each), total capped at 250 ms. Lead items travel most (`weight` 1.0), support items less, decoration `weight: 0` (fade only).
- `Entrance` plays once per mount and never replays on rebuild.
- Exits are simultaneous; do not reverse-stagger.
- Direction follows the mental model: forward pushes in from the right, back leaves to the right.

## Haptics map

| Interaction | Haptic |
|---|---|
| Tab / segment / picker change, slider notch | `selection` |
| Primary button commit, chip toggle | `light` |
| Long press, drag snap into place | `medium` |
| Destructive confirm, hard limit reached | `heavy` |
| Save, pairing connected, ride finished | `success` (light then medium, 70 ms) |
| Soft validation issue, service due | `warning` |
| Failed action, BLE lost, delete failed | `error` (heavy double, 90 ms) |

Fire on the same frame as the visual. `Pressable(haptic: ...)` fires on commit (pointer up inside), long press always plays `medium`. Disable globally with `Haptics.enabled = false`.

## Reduced motion

`SaddleMotion.reduced(context)` reads `MediaQuery.disableAnimationsOf`.

| Primitive | Reduced behaviour |
|---|---|
| `Pressable` | No scale; opacity dim snaps (no spring) |
| `SpringBuilder`, `AnimatedNumber`, `RollingDigits` | Jump to target |
| `Entrance` | Fade only, no delay offset travel |
| `Shimmer` | Static base-colour placeholder, controller stopped |
| Page and route transitions | Cross-fade |

## Primitives

```dart
Pressable(
  onTap: onSave,
  haptic: SaddleHaptic.light,
  semanticLabel: 'Save',
  child: card,
)

SpringBuilder(
  value: expanded ? 1 : 0,
  spring: SaddleSpring.smooth,
  child: content,
  builder: (context, v, child) => Opacity(opacity: v.clamp(0, 1), child: child),
)

controller.springTo(1, spring: SaddleSpring.sheet);

Entrance(delay: const Duration(milliseconds: 60), child: tile)
Column(children: EntranceStagger.wrap(children: tiles))

AnimatedNumber(value: speed, format: (v) => v.round().toString(), style: speedStyle)
RollingDigits(value: odometer, format: (v) => v.toStringAsFixed(1), style: monoStyle)

Shimmer(baseColor: base, highlightColor: highlight, child: skeletonShapes)

ThemeData(
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: SaddlePageTransitionsBuilder(),
      TargetPlatform.iOS: SaddlePageTransitionsBuilder(),
    },
  ),
)

CustomRoute(transitionsBuilder: SaddleTransitions.fadeThrough, durationInMilliseconds: 280)
CustomRoute(transitionsBuilder: SaddleTransitions.sharedAxisVertical)
CustomRoute(transitionsBuilder: SaddleTransitions.scaleFadeFrom(alignment: Alignment.bottomRight))
```

Page transitions: iOS/macOS delegate to the Cupertino builder (parallax and interactive back swipe) plus a subtle scrim dim on the outgoing page. Other platforms use a horizontal push (new page from the right with `emphasizedCurve`, old page shifts 30 percent left and dims 8 percent). Android system back is unaffected.

## Rules of thumb

- Touch targets stay at least 48 dp; `Pressable` does not enforce size, wrap with `ConstrainedBox`.
- Use `Tabular figures` for telemetry (`AnimatedNumber` adds them), so width does not jitter.
- Tweens only where a spring makes no sense (cross-fade, colour change).
