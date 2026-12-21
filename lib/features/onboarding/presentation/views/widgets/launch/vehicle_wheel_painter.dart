import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../../core/presentation/design/design.dart';
import '../shared/cowl_red.dart';

class VehicleWheelPainter extends CustomPainter {
  const VehicleWheelPainter({required SaddleColors colors}) : c = colors;
  final SaddleColors c;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(size.width / 2, size.height / 2);
    final dark = c.canvas;
    final steel = c.inkSecondary;
    final tireRect = Rect.fromCircle(center: Offset.zero, radius: 68);
    final p = Paint()
      ..shader = RadialGradient(
        colors: [dark, dark, Color.lerp(dark, steel, .23)!, dark],
        stops: const [0, .70, .89, 1],
      ).createShader(tireRect);
    canvas.drawCircle(Offset.zero, 68, p);
    p
      ..shader = null
      ..color = c.surface;
    canvas.drawCircle(Offset.zero, 49, p);
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = cowlRed(c, 700);
    canvas.drawCircle(Offset.zero, 48, p);
    p
      ..strokeWidth = 1
      ..color = steel.withValues(alpha: .4);
    canvas.drawCircle(Offset.zero, 45, p);
    for (var i = 0; i < 40; i++) {
      canvas
        ..drawLine(
          const Offset(0, -63),
          const Offset(4, -66),
          p..color = steel.withValues(alpha: .14),
        )
        ..rotate(math.pi / 20);
    }
    final metal = LinearGradient(
      colors: [steel, c.surface, steel],
    ).createShader(const Rect.fromLTWH(-10, -42, 26, 45));
    for (var i = 0; i < 6; i++) {
      final spoke = Path()
        ..moveTo(-8, 0)
        ..quadraticBezierTo(-13, -25, 7, -44)
        ..lineTo(17, -42)
        ..quadraticBezierTo(-1, -23, 2, -12)
        ..lineTo(20, -38)
        ..lineTo(24, -36)
        ..lineTo(8, -2)
        ..close();
      canvas
        ..drawPath(
          spoke,
          p
            ..style = PaintingStyle.fill
            ..shader = metal
            ..color = c.ink,
        )
        ..rotate(math.pi / 3);
    }
    canvas.drawCircle(
      Offset.zero,
      23,
      p
        ..shader = null
        ..color = Color.lerp(steel, dark, .43)!,
    );
    for (var i = 0; i < 12; i++) {
      canvas
        ..drawCircle(const Offset(0, -18), 1.8, p..color = dark)
        ..rotate(math.pi / 6);
    }
    canvas
      ..drawCircle(Offset.zero, 11, p..color = c.surface)
      ..drawCircle(Offset.zero, 5, p..color = steel);
  }

  @override
  bool shouldRepaint(VehicleWheelPainter oldDelegate) => c != oldDelegate.c;
}
