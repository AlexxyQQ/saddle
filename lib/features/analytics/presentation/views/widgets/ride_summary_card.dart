import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/ride_record.dart';
import '../../enums/distance_source_content.dart';
import '../../formatters/ride_format.dart';
import 'analytics_stat_tile.dart';

class RideSummaryCard extends StatelessWidget {
  const RideSummaryCard({required this.ride, required this.locale, super.key});

  static const double spacing = SaddleSpacing.sm;

  final RideRecord ride;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final summary = ride.summary;
    final fuel = summary.fuelUsed;
    final odometerStart = summary.odometerStartTenths;
    final odometerEnd = summary.odometerEndTenths;
    final odometer = [
      if (odometerStart != null)
        (LocaleKeys.features_analytics_odometerStart.tr(), odometerStart),
      if (odometerEnd != null)
        (LocaleKeys.features_analytics_odometerEnd.tr(), odometerEnd),
    ];
    final unconnectedTiles = [
      for (final (label, tenths) in odometer)
        AnalyticsStatTile(
          label: label,
          value: tenths / 10,
          format: (v) => RideFormat.km(value: v, locale: locale),
        ),
    ];
    final recordedTiles = [
      AnalyticsStatTile(
        label: LocaleKeys.features_analytics_duration.tr(),
        value: summary.durationS.toDouble(),
        format: (v) => RideFormat.duration(seconds: v.round()),
      ),
      AnalyticsStatTile(
        label: LocaleKeys.features_analytics_movingTime.tr(),
        value: summary.movingS.toDouble(),
        format: (v) => RideFormat.duration(seconds: v.round()),
      ),
      AnalyticsStatTile(
        label: LocaleKeys.features_analytics_avgSpeed.tr(),
        value: summary.avgMovingSpeedKmh.toDouble(),
        format: (v) => RideFormat.kmh(value: v, locale: locale),
      ),
      AnalyticsStatTile(
        label: LocaleKeys.features_analytics_topSpeed.tr(),
        value: summary.maxSpeedKmh.toDouble(),
        format: (v) => RideFormat.kmh(value: v, locale: locale),
      ),
      AnalyticsStatTile(
        label: LocaleKeys.features_analytics_economy.tr(),
        value: (summary.avgEconomy ?? 0).toDouble(),
        format: (v) => summary.avgEconomy == null
            ? RideFormat.none
            : RideFormat.kmpl(value: v, locale: locale),
      ),
      if (fuel != null)
        AnalyticsStatTile(
          label: LocaleKeys.features_analytics_fuelUsed.tr(),
          value: fuel.toDouble(),
          format: (v) =>
              LocaleKeys.features_analytics_bars.tr(args: ['${v.round()}']),
        ),
    ];
    final tiles = ride.unconnected ? unconnectedTiles : recordedTiles;
    return Column(
      key: const Key('ride_summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.md,
      children: [
        SaddleCard(
          padding: const EdgeInsets.all(SaddleSpacing.xl),
          child: Semantics(
            container: true,
            label:
                '${LocaleKeys.features_analytics_distance.tr()} '
                '${RideFormat.km(value: summary.distanceKm, locale: locale)}',
            excludeSemantics: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  LocaleKeys.features_analytics_distance.tr().toUpperCase(),
                  style: t.overline.copyWith(color: c.inkSecondary),
                ),
                const SizedBox(height: SaddleSpacing.xs),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: SpringBuilder(
                    value: summary.distanceKm,
                    initialValue: 0,
                    spring: SaddleSpring.gentle,
                    builder: (context, v, _) => Text(
                      RideFormat.km(value: v, locale: locale),
                      maxLines: 1,
                      softWrap: false,
                      style: t.displayXL.copyWith(color: c.ink),
                    ),
                  ),
                ),
                const SizedBox(height: SaddleSpacing.sm),
                Text(
                  RideFormat.meta(ride: ride, locale: locale),
                  style: t.footnote.copyWith(color: c.inkSecondary),
                ),
                const SizedBox(height: SaddleSpacing.xxs),
                Text(
                  summary.source.label,
                  style: t.caption.copyWith(color: c.inkTertiary),
                ),
              ],
            ),
          ),
        ),
        if (ride.unconnected)
          Column(
            key: const Key('ride_unconnected_note'),
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: SaddleSpacing.xxs,
            children: [
              Text(
                LocaleKeys.features_analytics_unconnectedRide.tr(),
                style: t.bodyStrong.copyWith(color: c.ink),
              ),
              Text(
                LocaleKeys.features_analytics_unconnectedNote.tr(),
                style: t.footnote.copyWith(color: c.inkSecondary),
              ),
            ],
          ),
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 480 ? 3 : 2;
            final width = (box.maxWidth - spacing * (columns - 1)) / columns;
            return Wrap(
              spacing: spacing,
              runSpacing: spacing,
              children: [
                for (final tile in tiles) SizedBox(width: width, child: tile),
              ],
            );
          },
        ),
      ],
    );
  }
}
