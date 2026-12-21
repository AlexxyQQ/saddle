import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/dashboard_navigation_cubit.dart';
import 'dashboard_card.dart';
import 'dashboard_card_error.dart';
import 'dashboard_card_skeleton.dart';

class DashboardNavigationCard extends StatelessWidget {
  const DashboardNavigationCard({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<DashboardNavigationCubit, DashboardNavigationState>(
      builder: (context, state) => SaddleAsyncSwitcher(
        stateKey: state.status,
        child: _content(context, state),
      ),
    );
  }

  Widget _content(BuildContext context, DashboardNavigationState state) {
    if (!state.status.isVisible) {
      return const SizedBox.shrink();
    }
    final Widget card;
    if (state.status.isLoading) {
      card = DashboardCardSkeleton(label: state.title, detail: state.detail);
    } else if (state.status.canRetry) {
      card = DashboardCardError(
        label: state.title,
        detail: state.detail,
        retryId: 'dashboard_navigation_retry',
        icon: Icons.assistant_navigation,
        onRetry: () => context.read<DashboardNavigationCubit>().watch(),
      );
    } else {
      final live = state.step?.distanceToTurnM;
      card = DashboardCard(
        label: state.title,
        value: state.distance,
        icon: state.icon,
        detail: state.detail,
        prominent: true,
        highlight: true,
        number: live?.toDouble(),
        format: (value) =>
            DashboardNavigationState.meters(value: value.round()),
      );
    }
    return Semantics(
      identifier: 'dashboard_navigation',
      liveRegion: true,
      container: true,
      child: KeyedSubtree(key: const Key('dashboard_navigation'), child: card),
    );
  }
}
