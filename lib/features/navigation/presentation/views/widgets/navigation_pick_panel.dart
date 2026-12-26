import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/enums/saved_place_kind.dart';
import '../../bloc/navigation_bloc.dart';
import '../../formatters/place_content.dart';

class NavigationPickPanel extends StatelessWidget {
  const NavigationPickPanel({required this.state, super.key});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    final bloc = context.read<NavigationBloc>();
    final picked = state.picked;
    return Column(
      key: const Key('navigation_pick_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.md,
      children: [
        if (picked == null)
          Text(
            LocaleKeys.features_navigation_pickHint.tr(),
            key: const Key('navigation_pick_hint'),
            style: t.body.copyWith(color: c.inkSecondary),
          )
        else ...[
          Semantics(
            liveRegion: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(picked.title, style: t.headline),
                Text(
                  picked.detail,
                  style: t.footnote.copyWith(color: c.inkSecondary),
                ),
              ],
            ),
          ),
          Semantics(
            identifier: 'navigation_pick_directions',
            child: SaddleButton(
              key: const Key('navigation_pick_directions'),
              label: LocaleKeys.features_navigation_directions.tr(),
              icon: Icons.directions_rounded,
              expand: true,
              onPressed: () => bloc.add(NavigationPlaceChosen(picked)),
            ),
          ),
          Row(
            spacing: SaddleSpacing.sm,
            children: [
              for (final (kind, label) in [
                (SavedPlaceKind.home, LocaleKeys.features_navigation_setHome),
                (SavedPlaceKind.work, LocaleKeys.features_navigation_setWork),
              ])
                Expanded(
                  child: Semantics(
                    identifier: 'navigation_pick_save_${kind.name}',
                    child: SaddleButton(
                      key: Key('navigation_pick_save_${kind.name}'),
                      label: label.tr(),
                      variant: SaddleButtonVariant.secondary,
                      size: SaddleButtonSize.compact,
                      expand: true,
                      onPressed: () => bloc.add(
                        NavigationSavedChanged(kind: kind, place: picked),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
