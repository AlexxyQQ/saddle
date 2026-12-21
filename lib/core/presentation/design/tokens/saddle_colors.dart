import 'package:flutter/material.dart';

@immutable
class SaddleColors extends ThemeExtension<SaddleColors> {
  const SaddleColors({
    required this.canvas,
    required this.surface,
    required this.surfaceRaised,
    required this.surfaceSunken,
    required this.stroke,
    required this.strokeStrong,
    required this.ink,
    required this.inkSecondary,
    required this.inkTertiary,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.warning,
    required this.onWarning,
    required this.warningSoft,
    required this.success,
    required this.onSuccess,
    required this.successSoft,
    required this.danger,
    required this.onDanger,
    required this.dangerSoft,
    required this.glassFill,
    required this.glassBorder,
    required this.scrim,
    required this.glow,
  });

  static const SaddleColors dark = SaddleColors(
    canvas: Color(0xFF0A0D14),
    surface: Color(0xFF131823),
    surfaceRaised: Color(0xFF1B2232),
    surfaceSunken: Color(0xFF0E121B),
    stroke: Color(0x1FFFFFFF),
    strokeStrong: Color(0x38FFFFFF),
    ink: Color(0xFFF8FAFC),
    inkSecondary: Color(0xFFA7B3C6),
    inkTertiary: Color(0xFF7F8CA3),
    accent: Color(0xFF38BDF8),
    onAccent: Color(0xFF04141F),
    accentSoft: Color(0x2938BDF8),
    warning: Color(0xFFFFB020),
    onWarning: Color(0xFF1F1400),
    warningSoft: Color(0x29FFB020),
    success: Color(0xFF22C55E),
    onSuccess: Color(0xFF031A0C),
    successSoft: Color(0x2922C55E),
    danger: Color(0xFFFF5C61),
    onDanger: Color(0xFF210507),
    dangerSoft: Color(0x29FF5C61),
    glassFill: Color(0xB8131823),
    glassBorder: Color(0x2EFFFFFF),
    scrim: Color(0xFF000000),
    glow: Color(0x6638BDF8),
  );

  static const SaddleColors light = SaddleColors(
    canvas: Color(0xFFF3F5F9),
    surface: Color(0xFFFFFFFF),
    surfaceRaised: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFE9EDF3),
    stroke: Color(0x140B1220),
    strokeStrong: Color(0x290B1220),
    ink: Color(0xFF0B1220),
    inkSecondary: Color(0xFF475569),
    inkTertiary: Color(0xFF64748B),
    accent: Color(0xFF0369A1),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0x1A0369A1),
    warning: Color(0xFFB45309),
    onWarning: Color(0xFFFFFFFF),
    warningSoft: Color(0x1FB45309),
    success: Color(0xFF15803D),
    onSuccess: Color(0xFFFFFFFF),
    successSoft: Color(0x1A15803D),
    danger: Color(0xFFC62828),
    onDanger: Color(0xFFFFFFFF),
    dangerSoft: Color(0x1AC62828),
    glassFill: Color(0xB8FFFFFF),
    glassBorder: Color(0x1F0B1220),
    scrim: Color(0xFF0B1220),
    glow: Color(0x330369A1),
  );

  final Color canvas;

  final Color surface;

  final Color surfaceRaised;

  final Color surfaceSunken;

  final Color stroke;

  final Color strokeStrong;

  final Color ink;

  final Color inkSecondary;

  final Color inkTertiary;

  final Color accent;

  final Color onAccent;

  final Color accentSoft;
  final Color warning;
  final Color onWarning;
  final Color warningSoft;
  final Color success;
  final Color onSuccess;
  final Color successSoft;
  final Color danger;
  final Color onDanger;
  final Color dangerSoft;

  final Color glassFill;

  final Color glassBorder;

  final Color scrim;

  final Color glow;

  static SaddleColors of(BuildContext context) =>
      Theme.of(context).extension<SaddleColors>() ?? dark;

  @override
  SaddleColors copyWith({
    Color? canvas,
    Color? surface,
    Color? surfaceRaised,
    Color? surfaceSunken,
    Color? stroke,
    Color? strokeStrong,
    Color? ink,
    Color? inkSecondary,
    Color? inkTertiary,
    Color? accent,
    Color? onAccent,
    Color? accentSoft,
    Color? warning,
    Color? onWarning,
    Color? warningSoft,
    Color? success,
    Color? onSuccess,
    Color? successSoft,
    Color? danger,
    Color? onDanger,
    Color? dangerSoft,
    Color? glassFill,
    Color? glassBorder,
    Color? scrim,
    Color? glow,
  }) => SaddleColors(
    canvas: canvas ?? this.canvas,
    surface: surface ?? this.surface,
    surfaceRaised: surfaceRaised ?? this.surfaceRaised,
    surfaceSunken: surfaceSunken ?? this.surfaceSunken,
    stroke: stroke ?? this.stroke,
    strokeStrong: strokeStrong ?? this.strokeStrong,
    ink: ink ?? this.ink,
    inkSecondary: inkSecondary ?? this.inkSecondary,
    inkTertiary: inkTertiary ?? this.inkTertiary,
    accent: accent ?? this.accent,
    onAccent: onAccent ?? this.onAccent,
    accentSoft: accentSoft ?? this.accentSoft,
    warning: warning ?? this.warning,
    onWarning: onWarning ?? this.onWarning,
    warningSoft: warningSoft ?? this.warningSoft,
    success: success ?? this.success,
    onSuccess: onSuccess ?? this.onSuccess,
    successSoft: successSoft ?? this.successSoft,
    danger: danger ?? this.danger,
    onDanger: onDanger ?? this.onDanger,
    dangerSoft: dangerSoft ?? this.dangerSoft,
    glassFill: glassFill ?? this.glassFill,
    glassBorder: glassBorder ?? this.glassBorder,
    scrim: scrim ?? this.scrim,
    glow: glow ?? this.glow,
  );

  @override
  SaddleColors lerp(ThemeExtension<SaddleColors>? other, double t) {
    if (other is! SaddleColors) {
      return this;
    }
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return SaddleColors(
      canvas: l(canvas, other.canvas),
      surface: l(surface, other.surface),
      surfaceRaised: l(surfaceRaised, other.surfaceRaised),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      stroke: l(stroke, other.stroke),
      strokeStrong: l(strokeStrong, other.strokeStrong),
      ink: l(ink, other.ink),
      inkSecondary: l(inkSecondary, other.inkSecondary),
      inkTertiary: l(inkTertiary, other.inkTertiary),
      accent: l(accent, other.accent),
      onAccent: l(onAccent, other.onAccent),
      accentSoft: l(accentSoft, other.accentSoft),
      warning: l(warning, other.warning),
      onWarning: l(onWarning, other.onWarning),
      warningSoft: l(warningSoft, other.warningSoft),
      success: l(success, other.success),
      onSuccess: l(onSuccess, other.onSuccess),
      successSoft: l(successSoft, other.successSoft),
      danger: l(danger, other.danger),
      onDanger: l(onDanger, other.onDanger),
      dangerSoft: l(dangerSoft, other.dangerSoft),
      glassFill: l(glassFill, other.glassFill),
      glassBorder: l(glassBorder, other.glassBorder),
      scrim: l(scrim, other.scrim),
      glow: l(glow, other.glow),
    );
  }
}
