import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_settings_bloc.dart';

class VehicleSendButton extends StatelessWidget {
  const VehicleSendButton({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final error = state.errorText;
    final hint = state.sendHint;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: SaddleSpacing.sm,
      children: [
        Semantics(
          identifier: 'vehicle_settings_send',
          child: SaddleButton(
            key: const Key('vehicle_settings_send'),
            icon: Icons.send_outlined,
            label: LocaleKeys.features_vehicleSettings_send.tr(),
            expand: true,
            loading: state.sending,
            onPressed: state.canSend
                ? () {
                    unawaited(Haptics.play(SaddleHaptic.medium));
                    context.read<VehicleSettingsBloc>().add(
                      const VehicleSettingsSendRequested(),
                    );
                  }
                : null,
          ),
        ),
        if (hint != null)
          Text(
            hint,
            textAlign: TextAlign.center,
            style: t.footnote.copyWith(color: c.inkSecondary),
          ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: SaddleCard(
              tone: SaddleTone.danger,
              padding: const EdgeInsets.all(SaddleSpacing.md),
              child: Text(
                error,
                key: const Key('vehicle_settings_error'),
                textAlign: TextAlign.center,
                style: t.callout.copyWith(color: c.danger),
              ),
            ),
          ),
      ],
    );
  }
}
