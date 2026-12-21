import 'dart:math' as math;

import 'package:flutter/material.dart';

class SonarRadarPainter extends CustomPainter {
  SonarRadarPainter({
    required this.phase,
    required this.accent,
    required this.gridColor,
    required this.sweeping,
  }) : super(repaint: phase);
  final Animation<double> phase;
  final Color accent;
  final Color gridColor;
  final bool sweeping;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide * .45;
    final bounds = Rect.fromCircle(center: center, radius: radius);
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..color = accent.withValues(alpha: .28);
    for (final scale in [.42, .71]) {
      canvas.drawCircle(center, radius * scale, ring);
    }
    const dash = math.pi / 96;
    for (var i = 0; i < 96; i++) {
      canvas.drawArc(bounds, i * 2 * dash, dash, false, ring);
    }
    final grid = Paint()..color = gridColor.withValues(alpha: .12);
    canvas
      ..drawLine(center - Offset(radius, 0), center + Offset(radius, 0), grid)
      ..drawLine(center - Offset(0, radius), center + Offset(0, radius), grid);
    if (!sweeping) {
      return;
    }
    for (var i = 0; i < 3; i++) {
      final wave = (phase.value + i / 3) % 1;
      ring.color = accent.withValues(alpha: .4 * (1 - wave));
      canvas.drawCircle(center, radius * (.2 + .8 * wave), ring);
    }
    final angle = (phase.value * 2 - .35) * math.pi;
    const trail = math.pi * .42;
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(angle - trail);
    final disc = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas
      ..drawArc(
        disc,
        0,
        trail,
        true,
        Paint()
          ..shader = SweepGradient(
            endAngle: trail,
            colors: [
              accent.withValues(alpha: 0),
              accent.withValues(alpha: .27),
            ],
          ).createShader(disc),
      )
      ..rotate(trail)
      ..drawLine(
        Offset.zero,
        Offset(radius, 0),
        Paint()
          ..color = accent
          ..strokeWidth = 1.5,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(SonarRadarPainter oldDelegate) =>
      phase != oldDelegate.phase ||
      accent != oldDelegate.accent ||
      gridColor != oldDelegate.gridColor ||
      sweeping != oldDelegate.sweeping;
}
