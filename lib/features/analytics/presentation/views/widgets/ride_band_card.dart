import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'analytics_section.dart';
import 'ride_bar_chart.dart';

class RideBandCard extends StatelessWidget {
  const RideBandCard({
    required this.title,
    required this.bounds,
    required this.values,
    required this.unitKey,
    super.key,
  });

  final String title;
  final List<int> bounds;
  final List<double> values;
  final String unitKey;

  @override
  Widget build(BuildContext context) {
    final labels = [
      for (var i = 0; i < bounds.length; i++)
        i + 1 == bounds.length
            ? '${bounds[i]}+'
            : '${bounds[i]}–${bounds[i + 1] - 1}',
    ];
    final format = NumberFormat.decimalPatternDigits(
      locale: Localizations.localeOf(context).toString(),
      decimalDigits: 1,
    );
    return AnalyticsSection(
      title: title,
      child: RideBarChart(
        values: values,
        labels: labels,
        valueLabel: (index, value) =>
            '${index < labels.length ? labels[index] : ''}: '
            '${unitKey.tr(args: [format.format(value)])}',
        semanticsLabel: [
          title,
          for (var i = 0; i < values.length && i < labels.length; i++)
            '${labels[i]}: ${unitKey.tr(args: [format.format(values[i])])}',
        ].join(', '),
      ),
    );
  }
}
