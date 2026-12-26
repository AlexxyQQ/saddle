import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import '../../enums/vehicle_settings_status.dart';
import 'vehicle_garage_card.dart';
import 'vehicle_settings_form.dart';
import 'vehicle_settings_message.dart';
import 'vehicle_settings_skeleton.dart';
import 'vehicle_settings_slots.dart';

class VehicleSettingsBody extends StatelessWidget {
  const VehicleSettingsBody({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) => SaddleAsyncSwitcher(
    stateKey: state.status,
    child: switch (state.status) {
      VehicleSettingsStatus.loading => Semantics(
        label: LocaleKeys.features_vehicleSettings_loading.tr(),
        liveRegion: true,
        child: const ExcludeSemantics(child: VehicleSettingsSkeleton()),
      ),
      VehicleSettingsStatus.empty => Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: SaddleSpacing.screenGutter,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            VehicleSettingsMessage(
              message: LocaleKeys.features_vehicleSettings_empty.tr(),
            ),
            const VehicleGarageCard(),
            ?VehicleSettingsSlots.maybeOf(context)?.appRows,
          ],
        ),
      ),
      VehicleSettingsStatus.failure => VehicleSettingsMessage(
        message:
            state.errorText ?? LocaleKeys.common_errors_somethingWentWrong.tr(),
        onRetry: () => context.read<VehicleSettingsBloc>().add(
          const VehicleSettingsStarted(),
        ),
      ),
      VehicleSettingsStatus.ready => VehicleSettingsForm(state: state),
    },
  );
}
