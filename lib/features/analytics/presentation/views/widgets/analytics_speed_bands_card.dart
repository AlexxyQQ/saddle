import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../domain/entities/period_stats.dart';
import '../../../domain/helpers/ride_math.dart';
import '../../formatters/ride_format.dart';
import 'analytics_section.dart';
import 'ride_bar_chart.dart';

class AnalyticsSpeedBandsCard extends StatelessWidget {
  const AnalyticsSpeedBandsCard({required this.stats, super.key});

  final PeriodStats stats;

  @override
  Widget build(BuildContext context) {
    final labels = [
      for (final band in RideMath.speedBands)
        LocaleKeys.features_analytics_speedBand.tr(args: ['$band']),
    ];
    final minutes = stats.speedBandMinutes;
    return AnalyticsSection(
      key: const Key('analytics_speed_bands'),
      title: LocaleKeys.features_analytics_speedBands.tr(),
      child: RideBarChart(
        height: 150,
        values: minutes,
        valueLabel: (index, value) =>
            '${index < labels.length ? labels[index] : ''}: '
            '${RideFormat.minutes(value: value)}',
        labels: labels,
        semanticsLabel: [
          for (var i = 0; i < labels.length && i < minutes.length; i++)
            '${labels[i]}: ${RideFormat.minutes(value: minutes[i])}',
        ].join(', '),
      ),
    );
  }
}
