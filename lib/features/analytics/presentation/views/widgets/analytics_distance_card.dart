import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../domain/entities/period_stats.dart';
import '../../../domain/entities/ride_bucket.dart';
import '../../../domain/enums/ride_period.dart';
import '../../formatters/ride_format.dart';
import 'analytics_section.dart';
import 'ride_bar_chart.dart';

class AnalyticsDistanceCard extends StatelessWidget {
  const AnalyticsDistanceCard({
    required this.stats,
    required this.locale,
    required this.period,
    super.key,
  });

  static const int maxLabels = 7;

  final PeriodStats stats;
  final String locale;
  final RidePeriod period;

  @override
  Widget build(BuildContext context) {
    final buckets = stats.buckets;
    final hourly = period == RidePeriod.today;
    final values = hourly
        ? stats.hourKm
        : [for (final bucket in buckets) bucket.km];
    final every = values.isEmpty ? 1 : (values.length / maxLabels).ceil();
    String full(int i) => hourly
        ? DateFormat.Hm(locale).format(DateTime.utc(2000, 1, 1, i))
        : buckets[i].monthly
        ? DateFormat.yMMM(locale).format(buckets[i].start)
        : DateFormat.MMMEd(locale).format(buckets[i].start);
    String label(RideBucket bucket) => bucket.monthly
        ? DateFormat.MMM(locale).format(bucket.start)
        : buckets.length <= 7
        ? DateFormat.E(locale).format(bucket.start)
        : DateFormat.d(locale).format(bucket.start);
    return AnalyticsSection(
      key: const Key('analytics_distance_chart'),
      title: LocaleKeys.features_analytics_distanceChart.tr(),
      child: RideBarChart(
        values: values,
        valueLabel: (index, value) =>
            '${full(index)} · ${RideFormat.km(value: value, locale: locale)}',
        labels: [
          for (var i = 0; i < values.length; i++)
            if (i % every != 0)
              ''
            else if (hourly)
              DateFormat.Hm(locale).format(DateTime.utc(2000, 1, 1, i))
            else
              label(buckets[i]),
        ],
        semanticsLabel: LocaleKeys.features_analytics_distanceChartLabel.tr(
          args: [NumberFormat('0.0', locale).format(stats.totalKm)],
        ),
      ),
    );
  }
}
