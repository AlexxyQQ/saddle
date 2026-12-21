import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';
import 'enums/saddle_metric_size.dart';
import 'enums/saddle_metric_trend.dart';

export 'enums/saddle_metric_size.dart';
export 'enums/saddle_metric_trend.dart';

String _defaultFormat(double v) => v.round().toString();

class SaddleMetricTile extends StatelessWidget {
  const SaddleMetricTile({
    required this.label,
    super.key,
    this.value,
    this.format = _defaultFormat,
    this.valueText,
    this.unit,
    this.icon,
    this.delta,
    this.trend = SaddleMetricTrend.flat,
    this.deltaTone,
    this.size = SaddleMetricSize.regular,
    this.spring = SaddleSpring.smooth,
  }) : assert(
         (value != null) != (valueText != null),
         'Provide exactly one of value or valueText',
       );

  final String label;
  final double? value;
  final String Function(double value) format;
  final String? valueText;
  final String? unit;
  final IconData? icon;

  final String? delta;
  final SaddleMetricTrend trend;

  final SaddleTone? deltaTone;
  final SaddleMetricSize size;
  final SaddleSpring spring;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);

    final valueStyle = switch (size) {
      SaddleMetricSize.compact => t.numericLarge.copyWith(
        fontSize: 22,
        height: 28 / 22,
      ),
      SaddleMetricSize.regular => t.numericLarge.copyWith(
        fontSize: 34,
        height: 40 / 34,
      ),
      SaddleMetricSize.hero => t.displayXL,
    }.copyWith(color: c.ink);
    final unitStyle = (size == SaddleMetricSize.hero ? t.title2 : t.callout)
        .copyWith(color: c.inkSecondary);

    final number = value != null
        ? AnimatedNumber(
            value: value!,
            format: format,
            style: valueStyle,
            spring: spring,
          )
        : Text(valueText!, style: valueStyle, maxLines: 1, softWrap: false);
    final spoken = value != null ? format(value!) : valueText!;

    final tone =
        deltaTone ??
        switch (trend) {
          SaddleMetricTrend.up => SaddleTone.success,
          SaddleMetricTrend.down => SaddleTone.danger,
          SaddleMetricTrend.flat => SaddleTone.neutral,
        };
    final trendIcon = switch (trend) {
      SaddleMetricTrend.up => Icons.arrow_upward_rounded,
      SaddleMetricTrend.down => Icons.arrow_downward_rounded,
      SaddleMetricTrend.flat => Icons.remove_rounded,
    };

    return Semantics(
      container: true,
      label: [label, spoken, ?unit, ?delta].join(' '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 14, color: c.inkTertiary),
                const SizedBox(width: SaddleSpacing.xs),
              ],
              Flexible(
                child: Text(
                  label.toUpperCase(),
                  style: t.overline.copyWith(color: c.inkSecondary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: SaddleSpacing.xs),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                number,
                if (unit != null) ...[
                  const SizedBox(width: SaddleSpacing.xs),
                  Text(unit!, style: unitStyle),
                ],
              ],
            ),
          ),
          if (delta != null) ...[
            const SizedBox(height: SaddleSpacing.sm),
            DecoratedBox(
              decoration: ShapeDecoration(
                color: tone.soft(c),
                shape: const StadiumBorder(),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaddleSpacing.sm,
                  vertical: SaddleSpacing.xxs,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(trendIcon, size: 12, color: tone.foreground(c)),
                    const SizedBox(width: SaddleSpacing.xxs),
                    Text(
                      delta!,
                      style: t.caption.copyWith(color: tone.foreground(c)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
