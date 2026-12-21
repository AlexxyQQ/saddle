import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class DashboardFuelGauge extends StatelessWidget {
  const DashboardFuelGauge({
    required this.bars,
    required this.total,
    required this.empty,
    super.key,
  });
  final int bars;
  final int total;
  final bool empty;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final duration = SaddleMotion.duration(context, SaddleMotion.standard);
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: c.surface,
        shape: SaddleRadii.pillShape(side: BorderSide(color: c.stroke)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SaddleSpacing.md,
          vertical: SaddleSpacing.sm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_gas_station_outlined,
              color: empty ? c.danger : c.accent,
              size: 16,
            ),
            const SizedBox(width: SaddleSpacing.xs),
            for (var i = 0; i < total; i++)
              AnimatedContainer(
                duration: duration,
                curve: SaddleMotion.emphasizedCurve,
                width: 6,
                height: 14,
                margin: const EdgeInsetsDirectional.only(start: 3),
                decoration: BoxDecoration(
                  color: i < bars ? c.accent : c.strokeStrong,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
