import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/presentation/design/design.dart';

class OnboardingStepIndicator extends StatelessWidget {
  const OnboardingStepIndicator({required this.currentStep, super.key})
    : assert(
        currentStep >= 1 && currentStep <= stepCount,
        'currentStep is 1-based and at most stepCount',
      );

  static const int stepCount = 3;

  final int currentStep;

  static const double _dot = 6;
  static const double _activeWidth = 18;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    return Semantics(
      container: true,
      label: LocaleKeys.features_onboarding_stepLabel.tr(
        namedArgs: {'current': '$currentStep', 'total': '$stepCount'},
      ),
      excludeSemantics: true,
      child: DecoratedBox(
        key: const Key('onboarding_step_indicator'),
        decoration: ShapeDecoration(
          color: c.glassFill,
          shape: SaddleRadii.pillShape(side: BorderSide(color: c.glassBorder)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SaddleSpacing.md,
            vertical: SaddleSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var step = 1; step <= stepCount; step++) ...[
                if (step > 1) const SizedBox(width: SaddleSpacing.xs + 2),
                SpringBuilder(
                  value: step == currentStep ? 1 : 0,
                  spring: SaddleSpring.bouncy,
                  builder: (context, v, _) => Opacity(
                    opacity: (0.35 + 0.65 * v).clamp(0.0, 1.0),
                    child: SizedBox(
                      width: _dot + (_activeWidth - _dot) * v,
                      height: _dot,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Color.lerp(c.ink, c.accent, v),
                          borderRadius: SaddleRadii.pillAll,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
