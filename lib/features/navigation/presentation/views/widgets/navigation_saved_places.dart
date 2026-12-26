import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/place.dart';
import '../../../domain/enums/saved_place_kind.dart';
import '../../bloc/navigation_bloc.dart';
import '../../enums/navigation_place_action.dart';
import 'navigation_place_tile.dart';

class NavigationSavedPlaces extends StatelessWidget {
  const NavigationSavedPlaces({required this.state, super.key});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _row(
          context,
          kind: SavedPlaceKind.home,
          place: state.book.home,
          title: LocaleKeys.features_navigation_home.tr(),
          icon: Icons.home_outlined,
        ),
        _row(
          context,
          kind: SavedPlaceKind.work,
          place: state.book.work,
          title: LocaleKeys.features_navigation_work.tr(),
          icon: Icons.work_outline_rounded,
        ),
      ],
    );
  }

  Widget _row(
    BuildContext context, {
    required SavedPlaceKind kind,
    required Place? place,
    required String title,
    required IconData icon,
  }) {
    final bloc = context.read<NavigationBloc>();
    final saved = place;
    if (saved == null) {
      return Semantics(
        identifier: 'navigation_saved_${kind.name}',
        child: SaddleListTile(
          key: Key('navigation_saved_${kind.name}'),
          title: title,
          subtitle: LocaleKeys.features_navigation_notSet.tr(),
          icon: icon,
          tone: SaddleTone.neutral,
        ),
      );
    }
    return NavigationPlaceTile(
      key: Key('navigation_saved_${kind.name}'),
      place: saved,
      title: title,
      icon: icon,
      actions: const [NavigationPlaceAction.removeSaved],
      onTap: () => bloc.add(NavigationPlaceChosen(saved)),
      onAction: (_) => bloc.add(NavigationSavedChanged(kind: kind)),
    );
  }
}
