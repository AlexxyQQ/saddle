import 'package:flutter/widgets.dart';

abstract final class SaddleMotion {
  static const Duration instant = Duration(milliseconds: 100);
  static const Duration quick = Duration(milliseconds: 180);
  static const Duration standard = Duration(milliseconds: 280);
  static const Duration emphasized = Duration(milliseconds: 420);

  static const Curve standardCurve = Curves.easeOutCubic;
  static const Curve emphasizedCurve = Cubic(0.2, 0, 0, 1);
  static const Curve exitCurve = Curves.easeIn;

  static bool reduced(BuildContext context) =>
      MediaQuery.disableAnimationsOf(context);

  static T pick<T>(
    BuildContext context, {
    required T full,
    required T reducedValue,
  }) => reduced(context) ? reducedValue : full;

  static Duration duration(BuildContext context, Duration full) =>
      reduced(context) ? Duration.zero : full;
}
