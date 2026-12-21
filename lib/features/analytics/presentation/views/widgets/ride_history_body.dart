import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/params/ride_filter.dart';
import '../../bloc/ride_history_bloc.dart';
import '../../formatters/ride_format.dart';
import 'analytics_error_view.dart';
import 'ride_day_header.dart';
import 'ride_stat_trailing.dart';
import 'ride_tile.dart';

class RideHistoryBody extends StatelessWidget {
  const RideHistoryBody({
    required this.state,
    required this.locale,
    required this.today,
    super.key,
  });

  static const double maxWidth = 720;

  static const double stackedTextScale = 1.3;

  final RideHistoryState state;
  final String locale;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<RideHistoryBloc>();
    if (state.showInitialLoader) {
      return SliverToBoxAdapter(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: maxWidth),
            child: Semantics(
              label: LocaleKeys.features_analytics_loading.tr(),
              liveRegion: true,
              child: const SaddleSkeletonList(
                key: Key('ride_history_loader'),
                itemCount: 6,
              ),
            ),
          ),
        ),
      );
    }
    if (state.showBlockingError) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: AnalyticsErrorView(
          message: state.failureMessage,
          retryId: 'ride_history_retry',
          onRetry: () => bloc.add(const PagedListRefreshed()),
        ),
      );
    }
    if (state.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: state.isFiltered
            ? SaddleStateView.empty(
                key: const Key('ride_history_empty'),
                icon: Icons.search_off_rounded,
                title: LocaleKeys.features_analytics_historyEmpty.tr(),
                primaryLabel: LocaleKeys.features_analytics_clearFilters.tr(),
                primaryId: 'ride_history_clear_filters',
                onPrimary: () =>
                    bloc.add(const PagedListQueryChanged(RideFilter())),
              )
            : SaddleStateView.empty(
                key: const Key('ride_history_empty'),
                icon: Icons.two_wheeler_rounded,
                title: LocaleKeys.features_analytics_empty.tr(),
                message: LocaleKeys.features_analytics_emptyHint.tr(),
              ),
      );
    }
    final count = state.items.length;
    final stacked =
        MediaQuery.textScalerOf(context).scale(1) > stackedTextScale;
    final statLabel = LocaleKeys.features_analytics_topSpeed.tr();
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.crossAxisExtent;
        final inset = width > maxWidth
            ? (width - maxWidth) / 2
            : SaddleSpacing.screenGutter;
        return SliverPadding(
          padding: EdgeInsets.fromLTRB(inset, 0, inset, SaddleSpacing.xxxl),
          sliver: SliverList.builder(
            key: const Key('ride_history_list'),
            itemCount: count + (state.hasMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == count) {
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: SaddleSpacing.lg,
                  ),
                  child: Center(
                    child: state.isLoadingMore
                        ? Semantics(
                            label: LocaleKeys.features_analytics_loadingMore
                                .tr(),
                            child: const SaddleSkeleton.block(height: 56),
                          )
                        : Semantics(
                            identifier: 'ride_history_more',
                            child: SaddleButton(
                              key: const Key('ride_history_more'),
                              variant: SaddleButtonVariant.ghost,
                              label: LocaleKeys.common_sentences_loadMore.tr(),
                              onPressed: state.canLoadMore
                                  ? () => bloc.add(
                                      const PagedListNextPageRequested(),
                                    )
                                  : null,
                            ),
                          ),
                  ),
                );
              }
              final ride = state.items[index];
              final speed = RideFormat.kmh(
                value: ride.summary.maxSpeedKmh,
                locale: locale,
              );
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (state.startsDay(index: index))
                    RideDayHeader(
                      key: Key('ride_history_day_$index'),
                      label: RideFormat.day(
                        ms: ride.summary.start,
                        today: today,
                        locale: locale,
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: SaddleSpacing.sm),
                    child: SaddleCard(
                      padding: const EdgeInsets.all(SaddleSpacing.xs),
                      child: RideTile(
                        ride: ride,
                        locale: locale,
                        showDate: !state.groupsByDay,
                        trailing: stacked || ride.unconnected
                            ? null
                            : RideStatTrailing(label: statLabel, value: speed),
                        detail: stacked && !ride.unconnected
                            ? '$statLabel $speed'
                            : null,
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}
