import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/navigation_bloc.dart';

class NavigationDisclosureCard extends StatelessWidget {
  const NavigationDisclosureCard({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    return Semantics(
      identifier: 'navigation_disclosure',
      container: true,
      child: SaddleCard(
        key: const Key('navigation_disclosure'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: SaddleSpacing.sm,
          children: [
            Semantics(
              header: true,
              child: Text(
                LocaleKeys.features_navigation_disclosure_title.tr(),
                style: t.headline,
              ),
            ),
            Text(
              LocaleKeys.features_navigation_disclosure_message.tr(),
              style: t.body.copyWith(color: c.inkSecondary),
            ),
            Semantics(
              identifier: 'navigation_disclosure_accept',
              child: SaddleButton(
                key: const Key('navigation_disclosure_accept'),
                label: LocaleKeys.features_navigation_disclosure_accept.tr(),
                expand: true,
                onPressed: () => context.read<NavigationBloc>().add(
                  const NavigationDisclosureAccepted(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
