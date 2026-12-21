import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';

class OnboardingBackdrop extends StatelessWidget {
  const OnboardingBackdrop({required this.horizonFraction, super.key})
    : assert(
        horizonFraction >= 0 && horizonFraction <= 1,
        'horizonFraction must be a fraction of the screen height',
      );

  final double horizonFraction;

  static const double glowTop = 56;

  static const double glowHeight = 384;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: c.canvas),
            Positioned(
              top: glowTop,
              left: 0,
              right: 0,
              height: glowHeight,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    radius: 0.9,
                    colors: [
                      c.accent.withValues(alpha: 0.16),
                      c.ink.withValues(alpha: 0.04),
                      c.accent.withValues(alpha: 0),
                    ],
                    stops: const [0, 0.42, 0.72],
                  ),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: horizonFraction,
                widthFactor: 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [c.glassFill, c.canvas],
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.topCenter,
                      child: SizedBox(
                        height: 1,
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                c.accent.withValues(alpha: 0),
                                c.accent.withValues(alpha: 0.2),
                                c.accent.withValues(alpha: 0),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
