import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import 'vehicle_settings_slots.dart';
import 'vehicle_toggle_row.dart';

class VehicleRideAssistTile extends StatelessWidget {
  const VehicleRideAssistTile({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<VehicleSettingsBloc>();
    final androidOnlyControls =
        Theme.of(context).platform == TargetPlatform.android;
    return SaddleSection(
      title: LocaleKeys.features_vehicleSettings_rideSection.tr(),
      child: SaddleCard(
        padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VehicleToggleRow(
              id: 'vehicle_settings_turns_switch',
              icon: Icons.turn_right_rounded,
              title: LocaleKeys.features_vehicleSettings_turns.tr(),
              subtitle: androidOnlyControls
                  ? LocaleKeys.features_vehicleSettings_turnsHint.tr()
                  : LocaleKeys.features_vehicleSettings_turnsHintIos.tr(),
              value: state.showTurns,
              onChanged: (value) =>
                  bloc.add(VehicleSettingsTurnsToggled(value)),
            ),
            VehicleToggleRow(
              id: 'vehicle_settings_caller_switch',
              icon: Icons.phone_in_talk_outlined,
              title: LocaleKeys.features_vehicleSettings_caller.tr(),
              subtitle: LocaleKeys.features_vehicleSettings_callerHint.tr(),
              value: state.showCaller,
              onChanged: (value) =>
                  bloc.add(VehicleSettingsCallerToggled(value)),
            ),
            ?VehicleSettingsSlots.maybeOf(context)?.callerSharing,
            if (androidOnlyControls) ...[
              VehicleToggleRow(
                id: 'vehicle_settings_message_counts_switch',
                icon: Icons.mark_chat_unread_outlined,
                title: LocaleKeys.features_vehicleSettings_messageCounts.tr(),
                subtitle: LocaleKeys.features_vehicleSettings_messageCountsHint
                    .tr(),
                value: state.messageCounts,
                onChanged: (value) =>
                    bloc.add(VehicleSettingsMessageCountsToggled(value)),
              ),
              VehicleToggleRow(
                id: 'vehicle_settings_call_buttons_switch',
                icon: Icons.touch_app_outlined,
                title: LocaleKeys.features_vehicleSettings_callButtons.tr(),
                subtitle: LocaleKeys.features_vehicleSettings_callButtonsHint
                    .tr(),
                value: state.callButtons,
                onChanged: (value) =>
                    bloc.add(VehicleSettingsCallButtonsToggled(value)),
              ),
              VehicleToggleRow(
                id: 'vehicle_settings_reject_sms_switch',
                icon: Icons.sms_outlined,
                title: LocaleKeys.features_vehicleSettings_rejectSms.tr(),
                subtitle: LocaleKeys.features_vehicleSettings_rejectSmsHint
                    .tr(),
                value: state.rejectSms,
                onChanged: state.callButtons
                    ? (value) =>
                          bloc.add(VehicleSettingsRejectSmsToggled(value))
                    : null,
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  SaddleSpacing.lg,
                  SaddleSpacing.sm,
                  SaddleSpacing.lg,
                  SaddleSpacing.xs,
                ),
                child: Semantics(
                  identifier: 'vehicle_settings_reject_message',
                  child: TextFormField(
                    key: const Key('vehicle_settings_reject_message'),
                    initialValue: state.rejectMessage,
                    enabled: state.canEditRejectMessage,
                    maxLength: state.rejectMessageMax,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: LocaleKeys
                          .features_vehicleSettings_rejectMessage
                          .tr(),
                      helperText: state.rejectMessageHint,
                      helperMaxLines: 3,
                    ),
                    onChanged: (value) =>
                        bloc.add(VehicleSettingsRejectMessageChanged(value)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
