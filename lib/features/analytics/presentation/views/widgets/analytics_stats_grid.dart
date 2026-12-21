import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/period_stats.dart';
import '../../formatters/ride_format.dart';
import '../../formatters/tile_span.dart';
import 'analytics_stat_tile.dart';

class AnalyticsStatsGrid extends StatelessWidget {
  const AnalyticsStatsGrid({
    required this.stats,
    required this.locale,
    super.key,
  });

  static const double spacing = SaddleSpacing.sm;

  final PeriodStats stats;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final change = stats.change;
    final economy = stats.avgEconomy;
    final tiles = <(AnalyticsStatTile, int)>[
      (
        AnalyticsStatTile(
          key: const Key('analytics_stat_distance'),
          label: LocaleKeys.features_analytics_distance.tr(),
          value: stats.totalKm,
          format: (v) => RideFormat.km(value: v, locale: locale),
          size: SaddleMetricSize.regular,
          delta: change == null
              ? null
              : RideFormat.change(value: change, locale: locale),
          trend: change == null || change >= 0
              ? SaddleMetricTrend.up
              : SaddleMetricTrend.down,
        ),
        2,
      ),
      (
        AnalyticsStatTile(
          key: const Key('analytics_stat_rides'),
          label: LocaleKeys.features_analytics_rides.tr(),
          value: stats.rides.toDouble(),
          format: (v) => RideFormat.count(value: v.round(), locale: locale),
        ),
        1,
      ),
      (
        AnalyticsStatTile(
          label: LocaleKeys.features_analytics_movingTime.tr(),
          value: stats.movingS.toDouble(),
          format: (v) => RideFormat.duration(seconds: v.round()),
        ),
        1,
      ),
      (
        AnalyticsStatTile(
          label: LocaleKeys.features_analytics_avgSpeed.tr(),
          value: stats.avgSpeedKmh.toDouble(),
          format: (v) => RideFormat.kmh(value: v, locale: locale),
        ),
        1,
      ),
      (
        AnalyticsStatTile(
          label: LocaleKeys.features_analytics_topSpeed.tr(),
          value: stats.topSpeedKmh.toDouble(),
          format: (v) => RideFormat.kmh(value: v, locale: locale),
        ),
        1,
      ),
      (
        AnalyticsStatTile(
          label: LocaleKeys.features_analytics_economy.tr(),
          value: (economy ?? 0).toDouble(),
          format: (v) => economy == null
              ? RideFormat.none
              : RideFormat.kmpl(value: v, locale: locale),
        ),
        1,
      ),
      (
        AnalyticsStatTile(
          label: LocaleKeys.features_analytics_activeDays.tr(),
          value: stats.activeDays.toDouble(),
          format: (v) => RideFormat.days(value: v.round()),
        ),
        1,
      ),
      (
        AnalyticsStatTile(
          label: LocaleKeys.features_analytics_streak.tr(),
          value: stats.longestStreakDays.toDouble(),
          format: (v) => RideFormat.days(value: v.round()),
        ),
        1,
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth >= 560 ? 4 : 2;
        final cell = (box.maxWidth - spacing * (columns - 1)) / columns;
        final used = tiles.fold<int>(0, (sum, tile) => sum + tile.$2);
        final remainder = used % columns;
        final spans = [
          for (final (index, (_, span)) in tiles.indexed)
            TileSpan.resolve(
              index: index,
              span: span,
              count: tiles.length,
              remainder: remainder,
              columns: columns,
            ),
        ];
        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final (index, (tile, _)) in tiles.indexed)
              SizedBox(
                width: cell * spans[index] + spacing * (spans[index] - 1),
                child: tile,
              ),
          ],
        );
      },
    );
  }
}
