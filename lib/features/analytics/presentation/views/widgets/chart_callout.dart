import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

abstract final class ChartCallout {
  static const double height = 26;
  static const double gap = 6;

  static const double headroom = height + gap;

  static void paint(
    Canvas canvas, {
    required double width,
    required String text,
    required double anchorX,
    required TextStyle style,
    required Color fill,
    required Color border,
    required TextDirection textDirection,
    required double opacity,
  }) {
    if (opacity <= 0) {
      return;
    }
    final color = style.color ?? const Color(0xFFFFFFFF);
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: style.copyWith(
          color: color.withValues(alpha: color.a * opacity),
        ),
      ),
      textDirection: textDirection,
      maxLines: 1,
    )..layout();
    final w = painter.width + SaddleSpacing.md * 2.0;
    final left = (anchorX - w / 2)
        .clamp(0.0, math.max(0.0, width - w))
        .toDouble();
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, 0, w, height),
      const Radius.circular(SaddleRadii.xs),
    );
    canvas
      ..drawRRect(
        rect,
        Paint()..color = fill.withValues(alpha: fill.a * opacity),
      )
      ..drawRRect(
        rect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = border.withValues(alpha: border.a * opacity),
      );
    painter.paint(
      canvas,
      Offset(left + SaddleSpacing.md, (height - painter.height) / 2),
    );
  }
}
