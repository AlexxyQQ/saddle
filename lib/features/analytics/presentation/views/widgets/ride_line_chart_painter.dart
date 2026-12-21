import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'chart_callout.dart';
import 'chart_scrub.dart';

class RideLineChartPainter extends CustomPainter {
  RideLineChartPainter({
    required this.from,
    required this.to,
    required this.enter,
    required this.morph,
    required this.selection,
    required this.scrub,
    required this.valueLabel,
    required this.lineColor,
    required this.axisColor,
    required this.markerRing,
    required this.calloutStyle,
    required this.calloutFill,
    required this.calloutBorder,
    required this.textDirection,
  }) : super(repaint: Listenable.merge([enter, morph, selection, scrub]));

  final List<double> from;
  final List<double> to;
  final Animation<double> enter;
  final Animation<double> morph;
  final Animation<double> selection;
  final ValueListenable<ChartScrub?> scrub;
  final String Function(double value) valueLabel;
  final Color lineColor;
  final Color axisColor;
  final Color markerRing;
  final TextStyle calloutStyle;
  final Color calloutFill;
  final Color calloutBorder;
  final TextDirection textDirection;

  @override
  void paint(Canvas canvas, Size size) {
    const plotTop = ChartCallout.headroom;
    final plotHeight = math.max(0.0, size.height - plotTop - 2);
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()
        ..color = axisColor
        ..strokeWidth = 1,
    );
    final count = to.length;
    if (count < 2) {
      return;
    }
    final t = morph.value;
    final values = [
      for (var i = 0; i < count; i++)
        (i < from.length ? from[i] : 0.0) +
            (to[i] - (i < from.length ? from[i] : 0.0)) * t,
    ];
    final maxValue = math.max(1.0, values.fold<double>(0, math.max));
    final step = size.width / (count - 1);
    Offset at(int i) =>
        Offset(i * step, size.height - values[i] / maxValue * plotHeight);

    final reach = enter.value.clamp(0.0, 1.0) * (count - 1);
    final whole = reach.floor().clamp(0, count - 1);
    final line = Path()..moveTo(at(0).dx, at(0).dy);
    for (var i = 1; i <= whole; i++) {
      line.lineTo(at(i).dx, at(i).dy);
    }
    var tip = at(whole);
    if (whole < count - 1) {
      tip = Offset.lerp(at(whole), at(whole + 1), reach - whole)!;
      line.lineTo(tip.dx, tip.dy);
    }
    final area = Path.from(line)
      ..lineTo(tip.dx, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              lineColor.withValues(alpha: 0.28),
              lineColor.withValues(alpha: 0),
            ],
          ).createShader(Rect.fromLTWH(0, plotTop, size.width, plotHeight)),
      )
      ..drawPath(
        line,
        Paint()
          ..color = lineColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );

    final active = scrub.value;
    final sel = selection.value.clamp(0.0, 1.0);
    if (active == null || sel <= 0) {
      return;
    }
    final position = (active.x / size.width).clamp(0.0, 1.0) * (count - 1);
    final low = position.floor().clamp(0, count - 1);
    final high = math.min(low + 1, count - 1);
    final value = values[low] + (values[high] - values[low]) * (position - low);
    final marker = Offset(
      active.x,
      size.height - value / maxValue * plotHeight,
    );
    canvas
      ..drawLine(
        Offset(marker.dx, plotTop),
        Offset(marker.dx, size.height),
        Paint()
          ..color = lineColor.withValues(alpha: 0.35 * sel)
          ..strokeWidth = 1,
      )
      ..drawCircle(
        marker,
        7 * sel,
        Paint()..color = markerRing.withValues(alpha: sel),
      )
      ..drawCircle(marker, 4.5 * sel, Paint()..color = lineColor);
    ChartCallout.paint(
      canvas,
      width: size.width,
      text: valueLabel(value),
      anchorX: active.x,
      style: calloutStyle,
      fill: calloutFill,
      border: calloutBorder,
      textDirection: textDirection,
      opacity: sel,
    );
  }

  @override
  bool shouldRepaint(RideLineChartPainter oldDelegate) =>
      !identical(oldDelegate.from, from) ||
      !identical(oldDelegate.to, to) ||
      oldDelegate.lineColor != lineColor ||
      oldDelegate.axisColor != axisColor ||
      oldDelegate.markerRing != markerRing ||
      oldDelegate.calloutStyle != calloutStyle ||
      oldDelegate.calloutFill != calloutFill ||
      oldDelegate.calloutBorder != calloutBorder ||
      oldDelegate.textDirection != textDirection;
}
