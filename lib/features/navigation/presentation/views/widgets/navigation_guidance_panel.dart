import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/enums/guidance_status.dart';
import '../../bloc/navigation_bloc.dart';
import '../../enums/guidance_status_content.dart';
import '../../formatters/navigation_format.dart';
import '../../formatters/place_content.dart';
import 'navigation_metric.dart';

class NavigationGuidancePanel extends StatelessWidget {
  const NavigationGuidancePanel({required this.state, super.key});

  final NavigationState state;

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    final locale = Localizations.localeOf(context).toString();
    final t = SaddleType.of(context);
    final c = SaddleColors.of(context);
    final bloc = context.read<NavigationBloc>();
    final guidance = state.guidance;
    final step = guidance.step;
    final status = guidance.status;
    final arrived = status == GuidanceStatus.arrived;
    final toneColor = status.tone.foreground(c);
    return Column(
      key: const Key('navigation_guidance_panel'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.md,
      children: [
        if (guidance.destination case final destination?)
          Semantics(
            header: true,
            child: Text(
              LocaleKeys.features_navigation_guidance_toDestination.tr(
                args: [destination.title],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: t.headline,
            ),
          ),
        Semantics(
          identifier: 'navigation_status',
          liveRegion: true,
          container: true,
          child: Row(
            key: const Key('navigation_status'),
            spacing: SaddleSpacing.sm,
            children: [
              Icon(status.icon, size: SaddleSpacing.xl, color: toneColor),
              Expanded(
                child: Text(
                  status.label,
                  style: t.bodyStrong.copyWith(color: toneColor),
                ),
              ),
            ],
          ),
        ),
        if (step != null && !arrived)
          Wrap(
            spacing: SaddleSpacing.xxl,
            runSpacing: SaddleSpacing.sm,
            children: [
              NavigationMetric(
                value: NavigationFormat.distance(meters: step.distanceLeftM),
              ),
              NavigationMetric(
                value: NavigationFormat.duration(seconds: step.etaSeconds),
                caption: LocaleKeys.features_navigation_preview_arrival.tr(
                  args: [
                    NavigationFormat.arrival(
                      seconds: step.etaSeconds,
                      now: DateTime.now(),
                      locale: locale,
                    ),
                  ],
                ),
              ),
            ],
          ),
        Semantics(
          identifier: 'navigation_stop',
          child: SaddleButton(
            key: const Key('navigation_stop'),
            label: arrived
                ? LocaleKeys.features_navigation_guidance_done.tr()
                : LocaleKeys.features_navigation_guidance_stop.tr(),
            variant: arrived
                ? SaddleButtonVariant.primary
                : SaddleButtonVariant.danger,
            icon: arrived ? Icons.check_rounded : Icons.stop_rounded,
            expand: true,
            onPressed: () => bloc.add(const NavigationGuidanceStopped()),
          ),
        ),
      ],
    );
  }
}
