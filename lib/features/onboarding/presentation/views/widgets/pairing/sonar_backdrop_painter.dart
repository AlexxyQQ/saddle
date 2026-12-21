import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';

class SonarBackdropPainter extends CustomPainter {
  const SonarBackdropPainter({required SaddleColors colors}) : c = colors;
  final SaddleColors c;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -.34),
          radius: .85,
          colors: [
            Color.alphaBlend(c.accent.withValues(alpha: .13), c.canvas),
            c.canvas,
          ],
        ).createShader(bounds),
    );
    final horizon = size.height * .62;
    final grid = Paint()
      ..strokeWidth = .8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          c.accent.withValues(alpha: .12),
          c.canvas.withValues(alpha: 0),
        ],
      ).createShader(Rect.fromLTRB(0, horizon, size.width, size.height));
    for (var i = -6; i <= 6; i++) {
      canvas.drawLine(
        Offset(size.width * (.5 + i * .06), horizon),
        Offset(size.width * (.5 + i * .38), size.height),
        grid,
      );
    }
    for (final depth in [0.0, .06, .16, .32, .56, .9]) {
      final y = horizon + (size.height - horizon) * depth;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
  }

  @override
  bool shouldRepaint(SonarBackdropPainter oldDelegate) => c != oldDelegate.c;
}
