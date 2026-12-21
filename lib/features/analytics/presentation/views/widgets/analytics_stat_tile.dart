import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class AnalyticsStatTile extends StatelessWidget {
  const AnalyticsStatTile({
    required this.label,
    required this.value,
    required this.format,
    this.delta,
    this.trend = SaddleMetricTrend.flat,
    this.size = SaddleMetricSize.compact,
    super.key,
  });

  final String label;
  final double value;
  final String Function(double value) format;
  final String? delta;
  final SaddleMetricTrend trend;
  final SaddleMetricSize size;

  @override
  Widget build(BuildContext context) => SaddleCard(
    padding: SaddleSpacing.cardInsetsCompact,
    child: SizedBox(
      width: double.infinity,
      child: SaddleMetricTile(
        label: label,
        value: value,
        format: format,
        delta: delta,
        trend: trend,
        size: size,
      ),
    ),
  );
}
