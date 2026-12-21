import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/period_stats.dart';
import '../../formatters/ride_format.dart';
import 'analytics_section.dart';
import 'ride_stat_trailing.dart';
import 'ride_tile.dart';

class AnalyticsRecordsCard extends StatelessWidget {
  const AnalyticsRecordsCard({
    required this.stats,
    required this.locale,
    super.key,
  });

  final PeriodStats stats;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final entries = [
      if (stats.longestRide case final ride?)
        (
          LocaleKeys.features_analytics_longest.tr(),
          RideFormat.km(value: ride.summary.distanceKm, locale: locale),
          ride,
        ),
      if (stats.fastestRide case final ride?)
        (
          LocaleKeys.features_analytics_fastest.tr(),
          RideFormat.kmh(value: ride.summary.maxSpeedKmh, locale: locale),
          ride,
        ),
      if (stats.bestEconomyRide case final ride?)
        (
          LocaleKeys.features_analytics_bestEconomy.tr(),
          RideFormat.kmpl(value: ride.summary.avgEconomy, locale: locale),
          ride,
        ),
    ];
    if (entries.isEmpty) {
      return const SizedBox.shrink();
    }
    return AnalyticsSection(
      key: const Key('analytics_records'),
      title: LocaleKeys.features_analytics_records.tr(),
      padding: const EdgeInsets.all(SaddleSpacing.xs),
      child: Column(
        children: [
          for (final (index, (label, value, ride)) in entries.indexed)
            RideTile(
              key: Key('analytics_record_$index'),
              ride: ride,
              locale: locale,
              trailing: RideStatTrailing(label: label, value: value),
            ),
        ],
      ),
    );
  }
}
