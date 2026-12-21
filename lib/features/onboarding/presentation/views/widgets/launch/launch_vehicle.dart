import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import 'vehicle_body_painter.dart';
import 'vehicle_wheel_painter.dart';

class LaunchVehicle extends StatelessWidget {
  const LaunchVehicle({required this.turns, super.key});

  final double turns;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    return FittedBox(
      child: SizedBox(
        width: 600,
        height: 448,
        child: Stack(
          children: [
            for (final position in [
              const Offset(65.52, 278.52),
              const Offset(425.52, 261.99),
            ])
              Positioned(
                left: position.dx,
                top: position.dy,
                width: 136.02,
                height: 136.02,
                child: RotationTransition(
                  turns: AlwaysStoppedAnimation(turns),
                  child: RepaintBoundary(
                    child: CustomPaint(painter: VehicleWheelPainter(colors: c)),
                  ),
                ),
              ),
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(painter: VehicleBodyPainter(colors: c)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
