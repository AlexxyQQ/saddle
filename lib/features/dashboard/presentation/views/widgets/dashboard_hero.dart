import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import 'dashboard_slots.dart';

class DashboardHero extends StatelessWidget {
  const DashboardHero({required this.connected, this.speedKmh, super.key});
  final bool connected;

  final int? speedKmh;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final speed = connected ? speedKmh : null;
    return AspectRatio(
      aspectRatio: 1.45,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(child: _art(context, c)),
          if (speed != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: SaddleSpacing.xs),
                child: Semantics(
                  liveRegion: false,
                  label: LocaleKeys.features_analytics_kmh.tr(args: ['$speed']),
                  excludeSemantics: true,
                  child: RollingDigits(
                    value: speed.toDouble(),
                    format: (value) => LocaleKeys.features_analytics_kmh.tr(
                      args: ['${value.round()}'],
                    ),
                    style: t.displayXL.copyWith(color: c.ink),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _art(BuildContext context, SaddleColors c) {
    return SizedBox.expand(
      child: TweenAnimationBuilder<double>(
        duration: SaddleMotion.duration(
          context,
          const Duration(milliseconds: 700),
        ),
        tween: Tween(end: connected ? 1 : 0),
        builder: (context, t, child) {
          final gray = (1 - t);
          return Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        c.accent.withValues(alpha: .23 * t),
                        c.canvas.withValues(alpha: 0),
                      ],
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: FractionallySizedBox(
                  widthFactor: .85,
                  heightFactor: .16,
                  child: FittedBox(
                    fit: BoxFit.fill,
                    child: SizedBox.square(
                      dimension: 100,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: RadialGradient(
                            colors: [
                              c.accent.withValues(alpha: .4 * t),
                              c.canvas.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: Opacity(
                  opacity: .42 + .58 * t,
                  child: ColorFiltered(
                    colorFilter: ColorFilter.matrix([
                      .213 * gray + t,
                      .715 * gray,
                      .072 * gray,
                      0,
                      0,
                      .213 * gray,
                      .715 * gray + t,
                      .072 * gray,
                      0,
                      0,
                      .213 * gray,
                      .715 * gray,
                      .072 * gray + t,
                      0,
                      0,
                      0,
                      0,
                      0,
                      1,
                      0,
                    ]),
                    child: child,
                  ),
                ),
              ),
            ],
          );
        },
        child:
            DashboardSlots.maybeOf(context)?.vehicle ?? const SizedBox.shrink(),
      ),
    );
  }
}
