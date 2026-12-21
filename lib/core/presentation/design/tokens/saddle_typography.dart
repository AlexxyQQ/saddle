import 'package:flutter/material.dart';

@immutable
class SaddleType extends ThemeExtension<SaddleType> {
  const SaddleType({
    required this.displayXL,
    required this.display,
    required this.title1,
    required this.title2,
    required this.headline,
    required this.body,
    required this.bodyStrong,
    required this.callout,
    required this.footnote,
    required this.caption,
    required this.overline,
    required this.numeric,
    required this.numericLarge,
  });

  static const String sansFamily = 'PlusJakartaSans';
  static const String monoFamily = 'JetBrainsMono';

  static TextStyle _sans(
    double size,
    double lineHeight,
    double tracking,
    double weight,
  ) => TextStyle(
    fontFamily: sansFamily,
    fontSize: size,
    height: lineHeight / size,
    letterSpacing: tracking,
    fontWeight: _w(weight),
    fontVariations: [FontVariation('wght', weight)],
  );

  static TextStyle _mono(
    double size,
    double lineHeight,
    double tracking,
    double weight,
  ) => TextStyle(
    fontFamily: monoFamily,
    fontSize: size,
    height: lineHeight / size,
    letterSpacing: tracking,
    fontWeight: _w(weight),
    fontVariations: [FontVariation('wght', weight)],
    fontFeatures: const [FontFeature.tabularFigures()],
  );

  static FontWeight _w(double w) =>
      FontWeight.values[((w / 100).round() - 1).clamp(0, 8)];

  static final SaddleType standard = SaddleType(
    displayXL: _mono(60, 64, -2.4, 700),
    display: _sans(40, 44, -1.0, 800),
    title1: _sans(30, 36, -0.7, 700),
    title2: _sans(22, 28, -0.4, 700),
    headline: _sans(17, 24, -0.2, 650),
    body: _sans(15, 22, 0, 400),
    bodyStrong: _sans(15, 22, 0, 600),
    callout: _sans(14, 20, 0, 500),
    footnote: _sans(13, 18, 0.05, 400),
    caption: _sans(12, 16, 0.1, 500),
    overline: _sans(11, 14, 1.0, 700),
    numeric: _mono(15, 20, -0.1, 500),
    numericLarge: _mono(28, 32, -0.8, 600),
  );

  final TextStyle displayXL;
  final TextStyle display;
  final TextStyle title1;
  final TextStyle title2;
  final TextStyle headline;
  final TextStyle body;
  final TextStyle bodyStrong;
  final TextStyle callout;
  final TextStyle footnote;
  final TextStyle caption;

  final TextStyle overline;

  final TextStyle numeric;
  final TextStyle numericLarge;

  static SaddleType of(BuildContext context) =>
      Theme.of(context).extension<SaddleType>() ?? standard;

  @override
  SaddleType copyWith({
    TextStyle? displayXL,
    TextStyle? display,
    TextStyle? title1,
    TextStyle? title2,
    TextStyle? headline,
    TextStyle? body,
    TextStyle? bodyStrong,
    TextStyle? callout,
    TextStyle? footnote,
    TextStyle? caption,
    TextStyle? overline,
    TextStyle? numeric,
    TextStyle? numericLarge,
  }) => SaddleType(
    displayXL: displayXL ?? this.displayXL,
    display: display ?? this.display,
    title1: title1 ?? this.title1,
    title2: title2 ?? this.title2,
    headline: headline ?? this.headline,
    body: body ?? this.body,
    bodyStrong: bodyStrong ?? this.bodyStrong,
    callout: callout ?? this.callout,
    footnote: footnote ?? this.footnote,
    caption: caption ?? this.caption,
    overline: overline ?? this.overline,
    numeric: numeric ?? this.numeric,
    numericLarge: numericLarge ?? this.numericLarge,
  );

  @override
  SaddleType lerp(ThemeExtension<SaddleType>? other, double t) {
    if (other is! SaddleType) {
      return this;
    }
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return SaddleType(
      displayXL: l(displayXL, other.displayXL),
      display: l(display, other.display),
      title1: l(title1, other.title1),
      title2: l(title2, other.title2),
      headline: l(headline, other.headline),
      body: l(body, other.body),
      bodyStrong: l(bodyStrong, other.bodyStrong),
      callout: l(callout, other.callout),
      footnote: l(footnote, other.footnote),
      caption: l(caption, other.caption),
      overline: l(overline, other.overline),
      numeric: l(numeric, other.numeric),
      numericLarge: l(numericLarge, other.numericLarge),
    );
  }
}
