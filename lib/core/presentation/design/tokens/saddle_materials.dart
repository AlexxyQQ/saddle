import 'package:flutter/material.dart';

@immutable
class SaddleMaterials extends ThemeExtension<SaddleMaterials> {
  const SaddleMaterials({
    required this.shadowNone,
    required this.shadowLow,
    required this.shadowMid,
    required this.shadowHigh,
    required this.accentGlow,
    required this.blurThin,
    required this.blurRegular,
    required this.blurThick,
    required this.scrimOpacity,
  });

  static const SaddleMaterials dark = SaddleMaterials(
    shadowNone: <BoxShadow>[],
    shadowLow: [
      BoxShadow(color: Color(0x66000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
    shadowMid: [
      BoxShadow(color: Color(0x73000000), blurRadius: 20, offset: Offset(0, 8)),
      BoxShadow(color: Color(0x40000000), blurRadius: 4, offset: Offset(0, 1)),
    ],
    shadowHigh: [
      BoxShadow(
        color: Color(0x8C000000),
        blurRadius: 40,
        spreadRadius: -4,
        offset: Offset(0, 20),
      ),
      BoxShadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 2)),
    ],
    accentGlow: [
      BoxShadow(color: Color(0x6638BDF8), blurRadius: 24, spreadRadius: -2),
    ],
    blurThin: 8,
    blurRegular: 20,
    blurThick: 36,
    scrimOpacity: 0.6,
  );

  static const SaddleMaterials light = SaddleMaterials(
    shadowNone: <BoxShadow>[],
    shadowLow: [
      BoxShadow(color: Color(0x140B1220), blurRadius: 6, offset: Offset(0, 1)),
    ],
    shadowMid: [
      BoxShadow(color: Color(0x1A0B1220), blurRadius: 18, offset: Offset(0, 6)),
      BoxShadow(color: Color(0x0F0B1220), blurRadius: 2, offset: Offset(0, 1)),
    ],
    shadowHigh: [
      BoxShadow(
        color: Color(0x290B1220),
        blurRadius: 36,
        spreadRadius: -6,
        offset: Offset(0, 18),
      ),
      BoxShadow(color: Color(0x140B1220), blurRadius: 6, offset: Offset(0, 2)),
    ],
    accentGlow: [
      BoxShadow(color: Color(0x330369A1), blurRadius: 20, spreadRadius: -4),
    ],
    blurThin: 8,
    blurRegular: 20,
    blurThick: 36,
    scrimOpacity: 0.4,
  );

  final List<BoxShadow> shadowNone;
  final List<BoxShadow> shadowLow;
  final List<BoxShadow> shadowMid;
  final List<BoxShadow> shadowHigh;

  final List<BoxShadow> accentGlow;

  final double blurThin;
  final double blurRegular;
  final double blurThick;

  final double scrimOpacity;

  static SaddleMaterials of(BuildContext context) =>
      Theme.of(context).extension<SaddleMaterials>() ?? dark;

  @override
  SaddleMaterials copyWith({
    List<BoxShadow>? shadowNone,
    List<BoxShadow>? shadowLow,
    List<BoxShadow>? shadowMid,
    List<BoxShadow>? shadowHigh,
    List<BoxShadow>? accentGlow,
    double? blurThin,
    double? blurRegular,
    double? blurThick,
    double? scrimOpacity,
  }) => SaddleMaterials(
    shadowNone: shadowNone ?? this.shadowNone,
    shadowLow: shadowLow ?? this.shadowLow,
    shadowMid: shadowMid ?? this.shadowMid,
    shadowHigh: shadowHigh ?? this.shadowHigh,
    accentGlow: accentGlow ?? this.accentGlow,
    blurThin: blurThin ?? this.blurThin,
    blurRegular: blurRegular ?? this.blurRegular,
    blurThick: blurThick ?? this.blurThick,
    scrimOpacity: scrimOpacity ?? this.scrimOpacity,
  );

  @override
  SaddleMaterials lerp(ThemeExtension<SaddleMaterials>? other, double t) {
    if (other is! SaddleMaterials) {
      return this;
    }
    List<BoxShadow> s(List<BoxShadow> a, List<BoxShadow> b) =>
        BoxShadow.lerpList(a, b, t)!;
    return SaddleMaterials(
      shadowNone: s(shadowNone, other.shadowNone),
      shadowLow: s(shadowLow, other.shadowLow),
      shadowMid: s(shadowMid, other.shadowMid),
      shadowHigh: s(shadowHigh, other.shadowHigh),
      accentGlow: s(accentGlow, other.accentGlow),
      blurThin: _d(blurThin, other.blurThin, t),
      blurRegular: _d(blurRegular, other.blurRegular, t),
      blurThick: _d(blurThick, other.blurThick, t),
      scrimOpacity: _d(scrimOpacity, other.scrimOpacity, t),
    );
  }

  static double _d(double a, double b, double t) => a + (b - a) * t;
}
