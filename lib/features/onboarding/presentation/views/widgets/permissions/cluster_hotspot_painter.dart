import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../enums/cluster_hotspot_tone.dart';

class ClusterHotspotPainter extends CustomPainter {
  ClusterHotspotPainter({
    required this.tone,
    required this.color,
    required this.pulse,
    required this.reduceMotion,
  }) : super(repaint: pulse);

  final ClusterHotspotTone tone;

  final Color color;

  final Animation<double> pulse;

  final bool reduceMotion;

  static const double dotDiameter = 13;

  static const double ringDiameter = 16;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    const radius = dotDiameter / 2;
    if (tone == ClusterHotspotTone.unavailable) {
      return;
    }
    final granted = tone == ClusterHotspotTone.granted;
    final breath = granted || reduceMotion
        ? 0.9
        : 0.71 + 0.23 * math.cos(pulse.value * math.pi * 2);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: breath * 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    if (!granted) {
      paintRing(canvas, center);
    }
  }

  void paintRing(Canvas canvas, Offset center) {
    final double scale;
    final double alpha;
    if (reduceMotion) {
      scale = 1.15;
      alpha = 0.5;
    } else {
      final progress = (pulse.value / 0.7).clamp(0.0, 1.0);
      scale = 0.85 + (1.48 - 0.85) * Curves.easeOutCubic.transform(progress);
      alpha = 0.78 * (1 - progress);
    }
    canvas.drawCircle(
      center,
      ringDiameter / 2 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = color.withValues(alpha: alpha),
    );
  }

  @override
  bool shouldRepaint(ClusterHotspotPainter oldDelegate) =>
      tone != oldDelegate.tone ||
      color != oldDelegate.color ||
      reduceMotion != oldDelegate.reduceMotion;
}
