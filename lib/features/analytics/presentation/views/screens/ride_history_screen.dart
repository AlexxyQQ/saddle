import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../app/router/app_router.gr.dart';
import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/generic/presentation/bloc/paged_list_bloc.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/ride_actions_bloc.dart';
import '../../bloc/ride_history_bloc.dart';
import '../widgets/widgets_exports.dart';

class RideHistoryScreen extends StatelessWidget {
  const RideHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final history = context.read<RideHistoryBloc>();
    return MultiBlocListener(
      listeners: [
        BlocListener<RideHistoryBloc, RideHistoryState>(
          listenWhen: (previous, current) =>
              current.showFailureBanner && previous.failure != current.failure,
          listener: (context, state) => SaddleToast.show(
            context,
            message: state.failureMessage!,
            tone: SaddleTone.danger,
          ),
        ),
        BlocListener<RideActionsBloc, RideActionsState>(
          listenWhen: (previous, current) =>
              (current.notice != null && previous.notice != current.notice) ||
              (current.failure != null && previous.failure != current.failure),
          listener: (context, state) => SaddleToast.show(
            context,
            message: state.message!,
            tone: state.isWarning ? SaddleTone.warning : SaddleTone.danger,
          ),
        ),
      ],
      child: BlocBuilder<RideHistoryBloc, RideHistoryState>(
        builder: (context, state) => NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.metrics.extentAfter < 400 && state.canLoadMore) {
              history.add(const PagedListNextPageRequested());
            }
            return false;
          },
          child: SaddleLargeTitleScaffold(
            title: LocaleKeys.features_analytics_listTitle.tr(),
            actions: [
              RideHistoryFilterButton(active: state.isFiltered),
              Semantics(
                identifier: 'ride_history_stats',
                child: SaddleIconButton(
                  key: const Key('ride_history_stats'),
                  variant: SaddleIconButtonVariant.plain,
                  icon: Icons.bar_chart_rounded,
                  semanticLabel: LocaleKeys.features_analytics_stats.tr(),
                  onPressed: () => unawaited(
                    context.router.root.push(const AnalyticsSummaryRoute()),
                  ),
                ),
              ),
              const RideActionsButton(),
            ],
            onRefresh: () {
              final completion = Completer<void>();
              history.add(PagedListRefreshed(completion: completion));
              return completion.future;
            },
            slivers: [
              SliverToBoxAdapter(
                child: Semantics(
                  identifier: 'ride_history_title',
                  header: true,
                  child: const SizedBox(key: Key('ride_history_title')),
                ),
              ),
              SliverToBoxAdapter(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: RideHistoryBody.maxWidth,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: SaddleSpacing.screenGutter,
                      ),
                      child: BlocBuilder<RideActionsBloc, RideActionsState>(
                        buildWhen: (previous, current) =>
                            previous.recording != current.recording ||
                            previous.location != current.location ||
                            previous.recordingDistanceM !=
                                current.recordingDistanceM,
                        builder: (context, actions) =>
                            RideRecordingBanner(state: actions, locale: locale),
                      ),
                    ),
                  ),
                ),
              ),
              RideHistoryBody(
                state: state,
                locale: locale,
                today: DateTime.now(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
