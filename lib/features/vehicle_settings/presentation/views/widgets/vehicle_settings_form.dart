import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import 'vehicle_garage_card.dart';
import 'vehicle_model_picker.dart';
import 'vehicle_music_tile.dart';
import 'vehicle_overspeed_tile.dart';
import 'vehicle_profile_prompt_card.dart';
import 'vehicle_ride_assist_tile.dart';
import 'vehicle_send_button.dart';
import 'vehicle_settings_slots.dart';
import 'vehicle_text_fields.dart';
import 'vehicle_weather_tile.dart';

class VehicleSettingsForm extends StatelessWidget {
  const VehicleSettingsForm({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) {
    final slots = VehicleSettingsSlots.maybeOf(context);
    final connection = slots?.connection;
    return Padding(
      key: const Key('vehicle_settings_form'),
      padding: const EdgeInsets.symmetric(
        horizontal: SaddleSpacing.screenGutter,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: EntranceStagger.wrap(
          children: [
            const VehicleProfilePromptCard(),
            VehicleModelPicker(state: state),
            VehicleTextFields(state: state),
            VehicleOverspeedTile(state: state),
            VehicleWeatherTile(state: state),
            VehicleMusicTile(state: state),
            VehicleRideAssistTile(state: state),
            ?slots?.clusterControl,
            ?connection,
            ?slots?.appRows,
            Padding(
              padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
              child: VehicleSendButton(state: state),
            ),
            const VehicleGarageCard(),
          ],
        ),
      ),
    );
  }
}
