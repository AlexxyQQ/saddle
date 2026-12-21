import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../formatters/ride_format.dart';
import '../../formatters/route_speed_palette.dart';

class RideRouteLegend extends StatelessWidget {
  const RideRouteLegend({
    required this.palette,
    required this.stops,
    required this.locale,
    this.distanceM,
    super.key,
  });

  static const double barHeight = 6;
  static const double barWidth = 96;

  final RouteSpeedPalette palette;
  final int stops;
  final double? distanceM;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final style = t.caption.copyWith(color: c.inkSecondary);
    final distance = distanceM;
    return Wrap(
      key: const Key('ride_route_legend'),
      spacing: SaddleSpacing.md,
      runSpacing: SaddleSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: SaddleSpacing.xs,
          children: [
            Text(LocaleKeys.features_analytics_routeSpeed.tr(), style: style),
            Text(RideFormat.kmh(value: 0, locale: locale), style: style),
            ExcludeSemantics(
              child: Container(
                width: barWidth,
                height: barHeight,
                decoration: BoxDecoration(
                  borderRadius: SaddleRadii.xsAll,
                  gradient: LinearGradient(colors: palette.colors),
                ),
              ),
            ),
            Text(
              RideFormat.kmh(value: palette.maxKmh.round(), locale: locale),
              style: style,
            ),
          ],
        ),
        if (stops > 0)
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: SaddleSpacing.xxs,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.pause_circle_filled_rounded,
                  color: c.warning,
                  size: SaddleSpacing.md,
                ),
              ),
              Text(
                LocaleKeys.features_analytics_routeStops.tr(args: ['$stops']),
                style: style,
              ),
            ],
          ),
        if (distance != null)
          Text(
            LocaleKeys.features_analytics_routeDistance.tr(
              args: [RideFormat.km(value: distance / 1000, locale: locale)],
            ),
            style: style,
          ),
      ],
    );
  }
}
