import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import 'vehicle_toggle_row.dart';

class VehicleWeatherTile extends StatelessWidget {
  const VehicleWeatherTile({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<VehicleSettingsBloc>();
    final weatherHint = state.weatherHint;
    final placeHint = state.placeHint;
    return Padding(
      padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
      child: SaddleCard(
        padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
        child: Column(
          children: [
            VehicleToggleRow(
              id: 'vehicle_settings_weather_switch',
              icon: Icons.wb_sunny_outlined,
              title: LocaleKeys.features_vehicleSettings_weather.tr(),
              subtitle:
                  weatherHint ??
                  LocaleKeys.features_vehicleSettings_weatherHint.tr(),
              value: state.showWeather,
              onChanged: (value) =>
                  bloc.add(VehicleSettingsWeatherToggled(value)),
            ),
            VehicleToggleRow(
              id: 'vehicle_settings_place_switch',
              icon: Icons.place_outlined,
              title: LocaleKeys.features_vehicleSettings_place.tr(),
              subtitle:
                  placeHint ??
                  LocaleKeys.features_vehicleSettings_placeHint.tr(),
              value: state.showPlace,
              onChanged: (value) =>
                  bloc.add(VehicleSettingsPlaceToggled(value)),
            ),
          ],
        ),
      ),
    );
  }
}
