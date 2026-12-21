import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../bloc/ride_detail_bloc.dart';
import '../../formatters/ride_format.dart';
import 'analytics_section.dart';
import 'ride_line_chart.dart';

class RideSpeedCard extends StatelessWidget {
  const RideSpeedCard({required this.state, super.key});

  final RideDetailState state;

  @override
  Widget build(BuildContext context) {
    final points = state.speedPoints;
    final locale = state.locale;
    return AnalyticsSection(
      key: const Key('ride_speed'),
      title: LocaleKeys.features_analytics_speedChart.tr(),
      child: points.length < 2
          ? Text(LocaleKeys.features_analytics_noSamples.tr())
          : RideLineChart(
              points: points,
              valueLabel: (value) =>
                  RideFormat.kmh(value: value, locale: locale),
              semanticsLabel: LocaleKeys.features_analytics_speedChartLabel.tr(
                args: ['${state.record?.summary.maxSpeedKmh ?? 0}'],
              ),
            ),
    );
  }
}
