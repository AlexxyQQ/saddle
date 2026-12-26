import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/presentation/failure_text.dart';
import '../../bloc/navigation_bloc.dart';
import '../../formatters/navigation_format.dart';
import '../../formatters/place_content.dart';
import 'navigation_metric.dart';

class NavigationPreviewPanel extends StatelessWidget {
  const NavigationPreviewPanel({required this.state, super.key});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final locale = Localizations.localeOf(context).toString();
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    final bloc = context.read<NavigationBloc>();
    final destination = state.destination;
    final route = state.route;
    return Column(
      key: const Key('navigation_preview_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.md,
      children: [
        if (destination != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(destination.title, style: t.headline),
              ),
              if (destination.detail.isNotEmpty)
                Text(
                  destination.detail,
                  style: t.footnote.copyWith(color: c.inkSecondary),
                ),
            ],
          ),
        if (state.routing)
          Semantics(
            label: LocaleKeys.features_navigation_preview_loading.tr(),
            liveRegion: true,
            child: const ClipRRect(
              key: Key('navigation_preview_loading'),
              borderRadius: SaddleRadii.pillAll,
              child: LinearProgressIndicator(minHeight: 4),
            ),
          )
        else if (state.noGps)
          _problem(
            context,
            title: LocaleKeys.features_navigation_preview_noGpsTitle.tr(),
            message: LocaleKeys.features_navigation_preview_noGpsMessage.tr(),
            onRetry: () => bloc.add(const NavigationRouteRetried()),
          )
        else if (state.routeFailure case final failure?)
          _problem(
            context,
            title: LocaleKeys.features_navigation_preview_errorTitle.tr(),
            message: failure.displayText,
            onRetry: () => bloc.add(const NavigationRouteRetried()),
          )
        else if (route != null) ...[
          Wrap(
            spacing: SaddleSpacing.xxl,
            runSpacing: SaddleSpacing.sm,
            children: [
              NavigationMetric(
                value: NavigationFormat.distance(meters: route.distanceM),
              ),
              NavigationMetric(
                value: NavigationFormat.duration(seconds: route.durationS),
                caption: LocaleKeys.features_navigation_preview_arrival.tr(
                  args: [
                    NavigationFormat.arrival(
                      seconds: route.durationS,
                      now: DateTime.now(),
                      locale: locale,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            LocaleKeys.features_navigation_preview_from.tr(),
            style: t.footnote.copyWith(color: c.inkSecondary),
          ),
          Semantics(
            identifier: 'navigation_start',
            child: SaddleButton(
              key: const Key('navigation_start'),
              label: LocaleKeys.features_navigation_preview_start.tr(),
              icon: Icons.navigation_rounded,
              expand: true,
              onPressed: () => bloc.add(const NavigationGuidanceStarted()),
            ),
          ),
        ],
      ],
    );
  }

  Widget _problem(
    BuildContext context, {
    required String title,
    required String message,
    required VoidCallback onRetry,
  }) {
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        key: const Key('navigation_preview_problem'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SaddleSpacing.sm,
        children: [
          Text(title, style: t.bodyStrong.copyWith(color: c.danger)),
          Text(message, style: t.body.copyWith(color: c.inkSecondary)),
          Semantics(
            identifier: 'navigation_preview_retry',
            child: SaddleButton(
              key: const Key('navigation_preview_retry'),
              label: LocaleKeys.features_navigation_retry.tr(),
              variant: SaddleButtonVariant.secondary,
              expand: true,
              onPressed: onRetry,
            ),
          ),
        ],
      ),
    );
  }
}
