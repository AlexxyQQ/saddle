import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import 'chart_callout.dart';
import 'chart_scrub.dart';

class RideBarChartPainter extends CustomPainter {
  RideBarChartPainter({
    required this.from,
    required this.to,
    required this.labels,
    required this.enter,
    required this.morph,
    required this.selection,
    required this.scrub,
    required this.valueLabel,
    required this.barColor,
    required this.axisColor,
    required this.labelStyle,
    required this.calloutStyle,
    required this.calloutFill,
    required this.calloutBorder,
    required this.textDirection,
  }) : super(repaint: Listenable.merge([enter, morph, selection, scrub]));

  static const double staggerSpread = 0.3;

  final List<double> from;
  final List<double> to;
  final List<String> labels;
  final Animation<double> enter;
  final Animation<double> morph;

  final Animation<double> selection;
  final ValueListenable<ChartScrub?> scrub;
  final String Function(int index, double value) valueLabel;
  final Color barColor;
  final Color axisColor;
  final TextStyle labelStyle;
  final TextStyle calloutStyle;
  final Color calloutFill;
  final Color calloutBorder;
  final TextDirection textDirection;

  late final List<TextPainter?> _labelPainters = [
    for (var i = 0; i < to.length; i++)
      i < labels.length && labels[i].isNotEmpty
          ? (TextPainter(
              text: TextSpan(text: labels[i], style: labelStyle),
              textDirection: textDirection,
              maxLines: 1,
            )..layout())
          : null,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final count = to.length;
    if (count == 0) {
      return;
    }
    final hasLabels = labels.any((label) => label.isNotEmpty);
    final labelHeight = hasLabels ? (labelStyle.fontSize ?? 12) * 1.6 : 0.0;
    final chartHeight = math.max(0.0, size.height - labelHeight);
    final plotHeight = math.max(0.0, chartHeight - ChartCallout.headroom - 2);
    final morphT = morph.value;
    final values = [
      for (var i = 0; i < count; i++)
        (i < from.length ? from[i] : 0.0) +
            (to[i] - (i < from.length ? from[i] : 0.0)) * morphT,
    ];
    final maxValue = values.fold<double>(0, math.max);
    final slot = size.width / count;
    final barWidth = math.max(1.0, slot * 0.7);
    canvas.drawLine(
      Offset(0, chartHeight),
      Offset(size.width, chartHeight),
      Paint()
        ..color = axisColor
        ..strokeWidth = 1,
    );
    final active = scrub.value;
    final sel = selection.value.clamp(0.0, 1.0);
    final enterT = enter.value;
    for (var i = 0; i < count; i++) {
      final offset = count == 1
          ? 0.0
          : staggerSpread * math.pow(i / (count - 1), 0.8).toDouble();
      final grow = ((enterT - offset) / (1 - offset)).clamp(0.0, 1.2);
      final height = maxValue > 0
          ? values[i] / maxValue * plotHeight * grow
          : 0.0;
      final left = i * slot + (slot - barWidth) / 2;
      if (height > 0.5) {
        final isSelected = active != null && active.index == i;
        final alpha = active == null
            ? 1.0
            : isSelected
            ? 1.0
            : 1 - 0.65 * sel;
        canvas.drawRRect(
          RRect.fromRectAndCorners(
            Rect.fromLTWH(left, chartHeight - height, barWidth, height),
            topLeft: const Radius.circular(SaddleRadii.xs / 2),
            topRight: const Radius.circular(SaddleRadii.xs / 2),
          ),
          Paint()..color = barColor.withValues(alpha: barColor.a * alpha),
        );
      }
      final label = _labelPainters[i];
      if (label != null) {
        final x = (i * slot + slot / 2 - label.width / 2)
            .clamp(0.0, math.max(0.0, size.width - label.width))
            .toDouble();
        label.paint(canvas, Offset(x, chartHeight + 4));
      }
    }
    if (active != null && sel > 0 && active.index < count) {
      ChartCallout.paint(
        canvas,
        width: size.width,
        text: valueLabel(active.index, to[active.index]),
        anchorX: active.x,
        style: calloutStyle,
        fill: calloutFill,
        border: calloutBorder,
        textDirection: textDirection,
        opacity: sel,
      );
    }
  }

  @override
  bool shouldRepaint(RideBarChartPainter oldDelegate) =>
      !identical(oldDelegate.from, from) ||
      !identical(oldDelegate.to, to) ||
      !listEquals(oldDelegate.labels, labels) ||
      oldDelegate.barColor != barColor ||
      oldDelegate.axisColor != axisColor ||
      oldDelegate.labelStyle != labelStyle ||
      oldDelegate.calloutStyle != calloutStyle ||
      oldDelegate.calloutFill != calloutFill ||
      oldDelegate.calloutBorder != calloutBorder ||
      oldDelegate.textDirection != textDirection;
}
