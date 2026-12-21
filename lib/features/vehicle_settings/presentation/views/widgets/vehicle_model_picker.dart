import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/enums/vehicle_series.dart';
import '../../bloc/vehicle_settings_bloc.dart';
import 'vehicle_model_option.dart';
import 'vehicle_series_group.dart';

class VehicleModelPicker extends StatelessWidget {
  const VehicleModelPicker({required this.state, super.key});

  final VehicleSettingsState state;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final picked = state.picked;
    return SaddleSection(
      title: LocaleKeys.features_vehicleSettings_modelSection.tr(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: SaddleSpacing.md,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: SaddleSpacing.xs,
            children: [
              Text(
                LocaleKeys.features_vehicleSettings_modelHint.tr(),
                style: t.footnote.copyWith(color: c.inkSecondary),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  state.usingText,
                  key: const Key('vehicle_settings_using'),
                  style: t.bodyStrong.copyWith(color: c.ink),
                ),
              ),
              Text(
                state.reportedText,
                key: const Key('vehicle_settings_reported'),
                style: t.footnote.copyWith(color: c.inkSecondary),
              ),
            ],
          ),
          SaddleCard(
            padding: const EdgeInsets.symmetric(vertical: SaddleSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                VehicleModelOption(
                  id: 'vehicle_settings_model_auto',
                  title: state.autoTitle,
                  selected: picked == null,
                  model: null,
                ),
                for (final series in VehicleSeries.values)
                  VehicleSeriesGroup(
                    key: Key('vehicle_settings_series_${series.name}'),
                    series: series,
                    picked: picked,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
