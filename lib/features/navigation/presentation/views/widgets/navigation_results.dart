import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/failure_text.dart';
import '../../bloc/navigation_bloc.dart';
import 'navigation_place_tile.dart';

class NavigationResults extends StatelessWidget {
  const NavigationResults({required this.state, super.key});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final bloc = context.read<NavigationBloc>();
    final failure = state.searchFailure;
    if (state.searching) {
      return const SaddleSkeletonList(
        key: Key('navigation_results_loading'),
        itemCount: 3,
        padding: EdgeInsets.zero,
      );
    }
    if (failure != null) {
      return SaddleStateView.error(
        key: const Key('navigation_results_error'),
        title: LocaleKeys.features_navigation_searchErrorTitle.tr(),
        message: failure.displayText,
        primaryLabel: LocaleKeys.features_navigation_retry.tr(),
        primaryId: 'navigation_results_retry',
        onPrimary: () => bloc.add(
          NavigationQueryChanged(
            query: state.query,
            languageCode: Localizations.localeOf(context).languageCode,
          ),
        ),
      );
    }
    if (state.results.isEmpty) {
      return SaddleStateView.empty(
        key: const Key('navigation_results_empty'),
        icon: Icons.search_off_rounded,
        title: LocaleKeys.features_navigation_emptyTitle.tr(),
        message: LocaleKeys.features_navigation_emptyMessage.tr(),
        primaryLabel: LocaleKeys.features_navigation_chooseOnMap.tr(),
        primaryId: 'navigation_results_pin',
        onPrimary: () => bloc.add(const NavigationPinRequested()),
      );
    }
    return Column(
      key: const Key('navigation_results'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final place in state.results)
          NavigationPlaceTile(
            place: place,
            onTap: () => bloc.add(NavigationPlaceChosen(place)),
          ),
      ],
    );
  }
}
