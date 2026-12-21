import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import 'vehicle_toggle_row.dart';

class VehicleOverspeedTile extends StatelessWidget {
  const VehicleOverspeedTile({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<VehicleSettingsBloc>();
    final enabled = state.settings?.overspeedOn ?? false;
    return Padding(
      padding: const EdgeInsets.only(bottom: SaddleSpacing.sectionGap),
      child: SaddleCard(
        tone: enabled ? SaddleTone.warning : SaddleTone.neutral,
        padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
        child: Column(
          children: [
            VehicleToggleRow(
              id: 'vehicle_settings_overspeed_switch',
              icon: Icons.speed_rounded,
              title: LocaleKeys.features_vehicleSettings_overspeed.tr(),
              subtitle: enabled ? state.overspeedText : null,
              value: enabled,
              onChanged: (value) =>
                  bloc.add(VehicleSettingsOverspeedToggled(value)),
            ),
            if (enabled)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SaddleSpacing.md,
                ),
                child: Semantics(
                  identifier: 'vehicle_settings_overspeed_slider',
                  child: Slider(
                    key: const Key('vehicle_settings_overspeed_slider'),
                    min: state.overspeedMin,
                    max: state.overspeedMax,
                    divisions: state.overspeedDivisions,
                    value: state.overspeedKmh.toDouble(),
                    label: state.overspeedText,
                    semanticFormatterCallback: (_) => state.overspeedText,
                    onChanged: (value) => bloc.add(
                      VehicleSettingsOverspeedChanged(value.round()),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
