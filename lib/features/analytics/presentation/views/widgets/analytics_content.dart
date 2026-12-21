import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/analytics_bloc.dart';
import '../../formatters/entrance_head.dart';
import 'analytics_distance_card.dart';
import 'analytics_period_selector.dart';
import 'analytics_records_card.dart';
import 'analytics_speed_bands_card.dart';
import 'analytics_stats_grid.dart';

class AnalyticsContent extends StatelessWidget {
  const AnalyticsContent({required this.state, super.key});

  static const double wideWidth = 840;

  static const int staggered = 4;

  final AnalyticsState state;

  @override
  Widget build(BuildContext context) {
    final stats = state.stats;
    final locale = state.locale;
    final summary = [
      AnalyticsPeriodSelector(period: state.period),
      if (state.isEmpty)
        SaddleCard(
          padding: const EdgeInsets.all(SaddleSpacing.xs),
          child: SaddleListTile(
            key: const Key('analytics_empty'),
            icon: Icons.insights_rounded,
            title: LocaleKeys.features_analytics_empty.tr(),
            subtitle: LocaleKeys.features_analytics_emptyHint.tr(),
          ),
        ),
      AnalyticsStatsGrid(stats: stats, locale: locale),
      AnalyticsDistanceCard(stats: stats, locale: locale, period: state.period),
    ];
    final side = [
      AnalyticsSpeedBandsCard(stats: stats),
      AnalyticsRecordsCard(stats: stats, locale: locale),
    ];
    const gap = SaddleSpacing.xxl;
    return LayoutBuilder(
      builder: (context, box) => Padding(
        key: const Key('analytics_content'),
        padding: const EdgeInsets.fromLTRB(
          SaddleSpacing.screenGutter,
          SaddleSpacing.xs,
          SaddleSpacing.screenGutter,
          SaddleSpacing.xxxl,
        ),
        child: box.maxWidth >= wideWidth
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: SaddleSpacing.lg,
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: gap,
                      children: EntranceHead.wrap(
                        items: summary,
                        count: staggered,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: gap,
                      children: EntranceStagger.wrap(
                        children: side,
                        baseDelay: const Duration(milliseconds: 90),
                      ),
                    ),
                  ),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: EntranceHead.wrap(
                  items: [...summary, ...side],
                  count: staggered,
                ),
              ),
      ),
    );
  }
}
