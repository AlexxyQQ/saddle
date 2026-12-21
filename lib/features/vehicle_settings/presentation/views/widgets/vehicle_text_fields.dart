import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/enums/display_pin.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import 'vehicle_line_field.dart';
import 'vehicle_pinned_display_picker.dart';

class VehicleTextFields extends StatelessWidget {
  const VehicleTextFields({required this.state, super.key});

  static const int riderNameMax = 17;
  static const int lineMax = 60;

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<VehicleSettingsBloc>();
    final settings = state.settings;
    final ntorq = state.resolvedModel.isNtorq;
    return SaddleSection(
      title: LocaleKeys.features_vehicleSettings_textSection.tr(),
      child: SaddleCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: SaddleSpacing.md,
          children: [
            Semantics(
              identifier: 'vehicle_settings_rider_name',
              child: TextFormField(
                key: const Key('vehicle_settings_rider_name'),
                initialValue: settings?.riderName ?? '',
                maxLength: riderNameMax,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: LocaleKeys.features_vehicleSettings_riderName.tr(),
                ),
                onChanged: (value) =>
                    bloc.add(VehicleSettingsRiderNameChanged(value)),
              ),
            ),
            VehicleLineField(
              id: 'vehicle_settings_line_one',
              label: LocaleKeys.features_vehicleSettings_lineOne.tr(),
              value: settings?.lineOne ?? '',
              maxLength: lineMax,
              suggestRange: ntorq,
              onChanged: (value) =>
                  bloc.add(VehicleSettingsLineOneChanged(value)),
            ),
            VehiclePinnedDisplayPicker(
              selected: settings?.pinnedDisplay ?? DisplayPin.off,
              onSelected: settings == null
                  ? null
                  : (pin) => bloc.add(VehicleSettingsPinnedDisplayChanged(pin)),
            ),
            VehicleLineField(
              id: 'vehicle_settings_line_two',
              label: LocaleKeys.features_vehicleSettings_lineTwo.tr(),
              value: settings?.lineTwo ?? '',
              maxLength: lineMax,
              suggestRange: ntorq,
              helper: LocaleKeys.features_vehicleSettings_linesHint.tr(),
              onChanged: (value) =>
                  bloc.add(VehicleSettingsLineTwoChanged(value)),
            ),
          ],
        ),
      ),
    );
  }
}
