import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../core/presentation/design/design.dart';
import '../../features/dashboard/presentation/views/widgets/widgets_exports.dart';
import '../../features/navigation/domain/enums/guidance_status.dart';
import '../../features/navigation/presentation/bloc/navigation_card_cubit.dart';
import '../../features/navigation/presentation/enums/guidance_status_content.dart';
import '../../features/navigation/presentation/formatters/navigation_format.dart';
import '../../features/navigation/presentation/formatters/place_content.dart';
import '../router/app_router.gr.dart';

class NavigationCard extends StatelessWidget {
  const NavigationCard({super.key});

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocBuilder<NavigationCardCubit, NavigationCardState>(
      builder: (context, state) {
        final guidance = state.guidance;
        final destination = guidance.destination;
        final step = guidance.step;
        final active = guidance.status != GuidanceStatus.idle;
        final card = DashboardCard(
          key: const Key('dashboard_navigate'),
          label: LocaleKeys.features_navigation_title.tr(),
          value: active && destination != null
              ? destination.title
              : LocaleKeys.features_navigation_card_idle.tr(),
          icon: active ? guidance.status.icon : Icons.navigation_outlined,
          highlight: guidance.active,
          detail: !active
              ? ''
              : [
                  guidance.status.label,
                  if (step != null && guidance.active) ...[
                    NavigationFormat.distance(meters: step.distanceLeftM),
                    NavigationFormat.duration(seconds: step.etaSeconds),
                  ],
                ].join(' · '),
          onTap: () => context.router.push(const NavigationRoute()),
          action: active
              ? Semantics(
                  identifier: 'dashboard_navigate_stop',
                  child: SaddleIconButton(
                    key: const Key('dashboard_navigate_stop'),
                    icon: Icons.stop_rounded,
                    semanticLabel: LocaleKeys.features_navigation_guidance_stop
                        .tr(),
                    onPressed: () => context.read<NavigationCardCubit>().stop(),
                  ),
                )
              : null,
        );
        return Semantics(
          identifier: 'dashboard_navigate',
          button: true,
          liveRegion: active,
          child: card,
        );
      },
    );
  }
}
