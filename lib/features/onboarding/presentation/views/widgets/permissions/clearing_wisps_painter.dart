import 'dart:math' as math;

import 'package:flutter/material.dart';

class ClearingWispsPainter extends CustomPainter {
  const ClearingWispsPainter({required this.progress, required this.color})
    : super(repaint: progress);

  final Animation<double> progress;

  final Color color;

  static const int count = 12;

  static const double frames = 72;

  @override
  void paint(Canvas canvas, Size size) {
    final elapsed = progress.value * frames;
    final paint = Paint();
    for (var i = 0; i < count; i++) {
      final random = math.Random(i * 7919 + 3);
      final alpha = 0.45 + random.nextDouble() * 0.2 - 0.014 * elapsed;
      if (alpha <= 0.01) {
        continue;
      }
      final x =
          random.nextDouble() * size.width +
          (random.nextDouble() - 0.3) * 2.5 * elapsed;
      final y =
          random.nextDouble() * size.height -
          (0.8 + random.nextDouble() * 1.4) * elapsed;
      final radius = (180 + random.nextDouble() * 180 + 2.4 * elapsed) / 2;
      final rotation =
          random.nextDouble() * math.pi * 2 +
          (random.nextDouble() - 0.5) * 0.02 * elapsed;
      final bounds = Rect.fromCenter(
        center: Offset.zero,
        width: radius * 2,
        height: radius * 1.5,
      );
      paint.shader = RadialGradient(
        colors: [
          color.withValues(alpha: alpha * 0.5),
          color.withValues(alpha: alpha * 0.22),
          color.withValues(alpha: 0),
        ],
        stops: const [0, 0.5, 1],
      ).createShader(bounds);
      canvas
        ..save()
        ..translate(x, y)
        ..rotate(rotation)
        ..drawOval(bounds, paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(ClearingWispsPainter oldDelegate) =>
      progress != oldDelegate.progress || color != oldDelegate.color;
}
