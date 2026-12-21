import 'package:flutter/widgets.dart';

class ShimmerSlideGradient extends GradientTransform {
  const ShimmerSlideGradient(this.fraction);

  final double fraction;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    final sign = textDirection == TextDirection.rtl ? -1.0 : 1.0;
    return Matrix4.translationValues(bounds.width * fraction * sign, 0, 0);
  }
}
