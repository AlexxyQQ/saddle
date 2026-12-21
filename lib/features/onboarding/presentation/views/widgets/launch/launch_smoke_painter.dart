import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'launch_smoke_particle.dart';

class LaunchSmokePainter extends CustomPainter {
  const LaunchSmokePainter({
    required this.particles,
    required this.puff,
    required this.tint,
    required Listenable repaint,
  }) : super(repaint: repaint);

  final List<LaunchSmokeParticle> particles;
  final ui.Image puff;
  final Color tint;

  static ui.Image createPuff({required Color color}) {
    const size = 256.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..translate(size / 2, size / 2)
      ..scale(size);
    for (final center in const [
      Offset(-.12, .03),
      Offset(.03, -.1),
      Offset(.12, .09),
    ]) {
      final bounds = Rect.fromCenter(center: center, width: .74, height: .62);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: .46),
            color.withValues(alpha: .28),
            color.withValues(alpha: 0),
          ],
          stops: const [0, .46, 1],
        ).createShader(bounds);
      canvas.drawOval(bounds, paint);
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(size.toInt(), size.toInt());
    picture.dispose();
    return image;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final source = Offset.zero & Size.square(puff.width.toDouble());
    final paint = Paint()..filterQuality = FilterQuality.low;
    for (final p in particles) {
      paint.color = tint.withValues(alpha: p.alpha.clamp(0, 1));
      canvas
        ..save()
        ..translate(p.x, p.y)
        ..rotate(p.rotation)
        ..drawImageRect(
          puff,
          source,
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(LaunchSmokePainter oldDelegate) =>
      puff != oldDelegate.puff ||
      tint != oldDelegate.tint ||
      particles != oldDelegate.particles;
}
