import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../config/constants/gen/locale_keys.g.dart';
import '../../core/presentation/design/design.dart';
import '../../core/presentation/presentation_exports.dart';
import '../../features/analytics/presentation/bloc/missed_ride_bloc.dart';
import '../../features/analytics/presentation/enums/missed_ride_choice.dart';
import '../../features/analytics/presentation/formatters/ride_format.dart';
import '../../features/analytics/presentation/views/widgets/widgets_exports.dart'
    show MissedRideDialog;
import '../../features/dashboard/presentation/views/widgets/widgets_exports.dart';

class MissedRideCard extends StatefulWidget {
  const MissedRideCard({super.key});

  @override
  State<MissedRideCard> createState() => _MissedRideCardState();
}

class _MissedRideCardState extends State<MissedRideCard> {
  bool _prompting = false;

  bool get _onScreen =>
      Visibility.of(context) && (ModalRoute.of(context)?.isCurrent ?? true);

  Future<void> _prompt() async {
    if (!mounted || _prompting || !_onScreen) {
      return;
    }
    final bloc = context.read<MissedRideBloc>();
    final ride = bloc.state.prompt;
    if (ride == null) {
      return;
    }
    _prompting = true;
    bloc.add(MissedRidePrompted(ride.id));
    final locale = Localizations.localeOf(context).toString();
    final choice = await ModalService.showPopup<MissedRideChoice>(
      context: context,
      builder: (_) => MissedRideDialog(ride: ride, locale: locale),
    );
    _prompting = false;
    if (bloc.isClosed) {
      return;
    }
    switch (choice) {
      case MissedRideChoice.save:
        bloc.add(MissedRideSaved(ride.id));
      case MissedRideChoice.discard:
        bloc.add(MissedRideDiscarded(ride.id));
      case MissedRideChoice.later || null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final onScreen = _onScreen;
    return BlocBuilder<MissedRideBloc, MissedRideState>(
      builder: (context, state) {
        if (onScreen && !_prompting && state.prompt != null) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => unawaited(_prompt()),
          );
        }
        if (!state.isVisible) {
          return const SizedBox.shrink();
        }
        final bloc = context.read<MissedRideBloc>();
        final ride = state.current;
        final error = state.errorText;
        return Padding(
          padding: const EdgeInsets.only(bottom: SaddleSpacing.md),
          child: Semantics(
            identifier: 'dashboard_missed_ride',
            container: true,
            child: DashboardCard(
              key: const Key('dashboard_missed_ride'),
              label: LocaleKeys.features_analytics_missed_cardTitle.tr(),
              value: '',
              icon: Icons.link_off_rounded,
              detail: ride == null
                  ? ''
                  : LocaleKeys.features_analytics_missed_cardDetail.tr(
                      args: [
                        RideFormat.km(value: ride.distanceKm, locale: locale),
                        RideFormat.since(ms: ride.fromT, locale: locale),
                      ],
                    ),
              action: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: SaddleSpacing.sm,
                children: [
                  if (error != null)
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        error,
                        key: const Key('dashboard_missed_ride_error'),
                        style: SaddleType.of(context).footnote.copyWith(
                          color: SaddleColors.of(context).danger,
                        ),
                      ),
                    ),
                  Wrap(
                    spacing: SaddleSpacing.sm,
                    runSpacing: SaddleSpacing.sm,
                    children: [
                      if (ride != null) ...[
                        Semantics(
                          identifier: 'dashboard_missed_ride_save',
                          container: true,
                          child: SaddleButton(
                            key: const Key('dashboard_missed_ride_save'),
                            label: LocaleKeys.features_analytics_missed_save
                                .tr(),
                            size: SaddleButtonSize.compact,
                            onPressed: state.busy
                                ? null
                                : () => bloc.add(MissedRideSaved(ride.id)),
                          ),
                        ),
                        Semantics(
                          identifier: 'dashboard_missed_ride_discard',
                          container: true,
                          child: SaddleButton(
                            key: const Key('dashboard_missed_ride_discard'),
                            label: LocaleKeys.features_analytics_missed_discard
                                .tr(),
                            variant: SaddleButtonVariant.ghost,
                            size: SaddleButtonSize.compact,
                            onPressed: state.busy
                                ? null
                                : () => bloc.add(MissedRideDiscarded(ride.id)),
                          ),
                        ),
                      ] else
                        Semantics(
                          identifier: 'dashboard_missed_ride_retry',
                          container: true,
                          child: SaddleButton(
                            key: const Key('dashboard_missed_ride_retry'),
                            label: LocaleKeys.common_words_retry.tr(),
                            variant: SaddleButtonVariant.tonal,
                            size: SaddleButtonSize.compact,
                            onPressed: () =>
                                bloc.add(const MissedRideStarted()),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
