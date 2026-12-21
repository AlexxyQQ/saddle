import 'package:flutter/painting.dart';

import '../../../../../../core/presentation/design/design.dart';

Color cowlRed(SaddleColors colors, int shade) {
  final lightness = switch (shade) {
    200 => 0.82,
    300 => 0.68,
    600 => 0.50,
    700 => 0.44,
    800 => 0.38,
    _ => 0.30,
  };
  final hsl = HSLColor.fromColor(colors.danger);
  return hsl.withLightness(lightness).withSaturation(0.78).toColor();
}
