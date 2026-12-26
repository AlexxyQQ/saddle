import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/navigation_bloc.dart';
import '../../enums/navigation_place_action.dart';
import 'navigation_credits.dart';
import 'navigation_disclosure_card.dart';
import 'navigation_place_tile.dart';
import 'navigation_results.dart';
import 'navigation_saved_places.dart';
import 'navigation_search_field.dart';

class NavigationSearchBody extends StatelessWidget {
  const NavigationSearchBody({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    return BlocBuilder<NavigationBloc, NavigationState>(
      builder: (context, state) {
        if (!state.loaded) {
          return const SaddleSkeletonList(key: Key('navigation_loading'));
        }
        return ListView(
          key: const Key('navigation_search_list'),
          padding: const EdgeInsets.symmetric(
            horizontal: SaddleSpacing.screenGutter,
            vertical: SaddleSpacing.lg,
          ),
          children: [
            if (!state.book.disclosed) ...[
              const NavigationDisclosureCard(),
              const SizedBox(height: SaddleSpacing.lg),
            ],
            NavigationSearchField(enabled: state.canSearch),
            const SizedBox(height: SaddleSpacing.lg),
            if (state.hasQuery)
              NavigationResults(state: state)
            else if (state.query.trim().isNotEmpty)
              Text(
                LocaleKeys.features_navigation_searchMinimum.tr(),
                style: t.footnote.copyWith(color: c.inkSecondary),
              )
            else
              ..._browse(context, state),
            const SizedBox(height: SaddleSpacing.lg),
            const NavigationCredits(),
          ],
        );
      },
    );
  }

  List<Widget> _browse(BuildContext context, NavigationState state) {
    final bloc = context.read<NavigationBloc>();
    return [
      Semantics(
        identifier: 'navigation_choose_on_map',
        button: true,
        child: SaddleListTile(
          key: const Key('navigation_choose_on_map'),
          title: LocaleKeys.features_navigation_chooseOnMap.tr(),
          icon: Icons.pin_drop_outlined,
          showChevron: true,
          onTap: () => bloc.add(const NavigationPinRequested()),
        ),
      ),
      SaddleSection(
        title: LocaleKeys.features_navigation_saved.tr(),
        child: NavigationSavedPlaces(state: state),
      ),
      if (state.book.recents.isNotEmpty)
        SaddleSection(
          title: LocaleKeys.features_navigation_recents.tr(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final place in state.book.recents)
                NavigationPlaceTile(
                  place: place,
                  icon: Icons.history_rounded,
                  actions: const [
                    NavigationPlaceAction.setHome,
                    NavigationPlaceAction.setWork,
                    NavigationPlaceAction.forget,
                  ],
                  onTap: () => bloc.add(NavigationPlaceChosen(place)),
                  onAction: (action) {
                    final event = action.eventFor(place: place);
                    if (event != null) {
                      bloc.add(event);
                    }
                  },
                ),
            ],
          ),
        ),
    ];
  }
}
