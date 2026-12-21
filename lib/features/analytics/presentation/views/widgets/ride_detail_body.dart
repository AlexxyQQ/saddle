import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/ride_detail.dart';
import '../../../domain/helpers/ride_math.dart';
import '../../bloc/ride_detail_bloc.dart';
import '../../enums/ride_detail_status.dart';
import 'analytics_error_view.dart';
import 'analytics_loading.dart';
import 'ride_band_card.dart';
import 'ride_route_map.dart';
import 'ride_speed_card.dart';
import 'ride_summary_card.dart';
import 'ride_turns_card.dart';

class RideDetailBody extends StatelessWidget {
  const RideDetailBody({required this.state, super.key});

  static const int staggered = 3;

  final RideDetailState state;

  @override
  Widget build(BuildContext context) {
    final detail = state.detail;
    final failed = state.status == RideDetailStatus.failure;
    return SaddleAsyncSwitcher(
      stateKey: failed
          ? RideDetailStatus.failure
          : detail == null
          ? RideDetailStatus.loading
          : RideDetailStatus.ready,
      child: failed
          ? SizedBox(
              height: 420,
              child: AnalyticsErrorView(
                message: state.errorText,
                retryId: 'ride_detail_retry',
                onRetry: () => context.read<RideDetailBloc>().add(
                  RideDetailStarted(state.id),
                ),
              ),
            )
          : detail == null
          ? const AnalyticsLoading(key: Key('ride_detail_loader'))
          : _content(context, detail),
    );
  }

  Widget _content(BuildContext context, RideDetail detail) {
    final sections = <Widget>[
      RideSummaryCard(ride: detail.record, locale: state.locale),
      if (!detail.record.unconnected) ...[
        if (detail.mapRoute.isNotEmpty)
          RideRouteMap(
            route: detail.mapRoute,
            samples: detail.samples,
            playback: true,
            stops: detail.stops,
            locale: state.locale,
          ),
        RideSpeedCard(state: state),
        for (final (id, title, bounds, values, unit) in [
          (
            'ride_speed_bands',
            LocaleKeys.features_analytics_speedBands,
            RideMath.speedBands,
            state.speedMinutes,
            LocaleKeys.features_analytics_minutes,
          ),
          (
            'ride_rpm_bands',
            LocaleKeys.features_analytics_rpmBands,
            RideMath.rpmBands,
            state.rpmMinutes,
            LocaleKeys.features_analytics_minutes,
          ),
          (
            'ride_economy_bands',
            LocaleKeys.features_analytics_economyBands,
            RideMath.speedBands,
            state.economyBands,
            LocaleKeys.features_analytics_kmpl,
          ),
        ])
          if (values.any((value) => value > 0))
            Semantics(
              identifier: id,
              child: RideBandCard(
                key: Key(id),
                title: title.tr(),
                bounds: bounds,
                values: values,
                unitKey: unit,
              ),
            ),
        if (detail.turns.isNotEmpty)
          RideTurnsCard(turns: detail.turns, locale: state.locale),
      ],
    ];
    return Padding(
      key: const Key('ride_detail_content'),
      padding: const EdgeInsets.fromLTRB(
        SaddleSpacing.screenGutter,
        SaddleSpacing.xs,
        SaddleSpacing.screenGutter,
        SaddleSpacing.xxxl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SaddleSpacing.xxl,
        children: [
          ...EntranceStagger.wrap(children: sections.take(staggered).toList()),
          ...sections.skip(staggered),
        ],
      ),
    );
  }
}
