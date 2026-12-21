import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../../core/presentation/design/design.dart';
import '../../../bloc/pairing/onboarding_pairing_bloc.dart';
import '../../../enums/pairing_status_content.dart';
import '../shared/widgets_exports.dart';
import 'pairing_device_pill.dart';

class PairingDetails extends StatelessWidget {
  const PairingDetails({required this.state, super.key});

  final OnboardingPairingState state;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    Localizations.localeOf(context);
    final bloc = context.read<OnboardingPairingBloc>();
    final event = state.primaryEvent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            state.status.title,
            style: t.title1.copyWith(color: c.ink),
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          liveRegion: true,
          child: Text(
            state.pairingDetailsMessage,
            key: const Key('onboarding_pairing_status'),
            style: t.body.copyWith(color: c.inkSecondary),
          ),
        ),
        if (state.vehicle case final vehicle?) ...[
          const SizedBox(height: 16),
          PairingDevicePill(vehicle: vehicle, status: state.status),
        ],
        const SizedBox(height: 16),
        OnboardingPillButton(
          identifier: state.ctaIdentifier,
          label: state.ctaLabel,
          icon: state.canRetry ? Icons.refresh : state.status.ctaIcon,
          onPressed: event == null ? null : () => bloc.add(event),
        ),
        const SizedBox(height: 8),
        OnboardingTextButton(
          identifier: 'onboarding_pairing_skip',
          label: LocaleKeys.features_onboarding_pairing_cta_skip.tr(),
          onPressed: state.canSkip
              ? () => bloc.add(const PairingSkipped())
              : null,
        ),
      ],
    );
  }
}
