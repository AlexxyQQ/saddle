import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/health_readings.dart';
import '../../bloc/vehicle_status_bloc.dart';
import '../../formatters/vehicle_status_format.dart';
import 'health_warnings.dart';
import 'status_metric_grid.dart';
import 'status_note.dart';
import 'status_section_card.dart';

class HealthSection extends StatelessWidget {
  const HealthSection({super.key});

  static const String _id = 'health';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocSelector<VehicleStatusBloc, VehicleStatusState, HealthReadings?>(
      selector: (state) => state.health,
      builder: (context, health) {
        if (health == null) {
          return const SizedBox.shrink();
        }
        final warnings = health.warnings;
        final service = health.serviceReminder;
        final mil = health.shownMilCode;
        final engine = health.engineTempC;
        final intake = health.intakeTempC;
        final volts = health.batteryVolts;
        final load = health.engineLoad;
        final runTime = health.engineRunTime;
        final tiles = <Widget>[
          if (service != null)
            SaddleMetricTile(
              key: const Key('vehicle_status_service'),
              label: LocaleKeys.features_vehicleStatus_health_service.tr(),
              valueText: VehicleStatusFormat.code(code: service),
              size: SaddleMetricSize.compact,
            ),
          if (mil != null)
            SaddleMetricTile(
              key: const Key('vehicle_status_mil'),
              label: LocaleKeys.features_vehicleStatus_health_mil.tr(),
              valueText: VehicleStatusFormat.code(code: mil),
              size: SaddleMetricSize.compact,
            ),
          if (engine != null)
            SaddleMetricTile(
              key: const Key('vehicle_status_engine_temp'),
              label: LocaleKeys.features_vehicleStatus_health_engineTemp.tr(),
              valueText: '$engine',
              unit: LocaleKeys.features_vehicleStatus_units_celsius.tr(),
              size: SaddleMetricSize.compact,
            ),
          if (intake != null)
            SaddleMetricTile(
              key: const Key('vehicle_status_intake_temp'),
              label: LocaleKeys.features_vehicleStatus_health_intakeTemp.tr(),
              valueText: '$intake',
              unit: LocaleKeys.features_vehicleStatus_units_celsius.tr(),
              size: SaddleMetricSize.compact,
            ),
          if (volts != null)
            SaddleMetricTile(
              key: const Key('vehicle_status_battery'),
              label: LocaleKeys.features_vehicleStatus_health_battery.tr(),
              valueText: VehicleStatusFormat.decimal(value: volts),
              unit: LocaleKeys.features_vehicleStatus_units_volts.tr(),
              size: SaddleMetricSize.compact,
            ),
          if (load != null)
            SaddleMetricTile(
              key: const Key('vehicle_status_engine_load'),
              label: LocaleKeys.features_vehicleStatus_health_engineLoad.tr(),
              valueText: '$load',
              size: SaddleMetricSize.compact,
            ),
          if (runTime != null)
            SaddleMetricTile(
              key: const Key('vehicle_status_run_time'),
              label: LocaleKeys.features_vehicleStatus_health_runTime.tr(),
              valueText: VehicleStatusFormat.duration(value: runTime),
              size: SaddleMetricSize.compact,
            ),
        ];
        return StatusSectionCard(
          identifier: _id,
          title: LocaleKeys.features_vehicleStatus_health_title.tr(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: SaddleSpacing.lg,
            children: [
              if (warnings != null) HealthWarnings(warnings: warnings),
              if (tiles.isNotEmpty) StatusMetricGrid(children: tiles),
              if (service != null || mil != null || load != null)
                StatusNote(
                  text: LocaleKeys.features_vehicleStatus_health_rawNote.tr(),
                ),
            ],
          ),
        );
      },
    );
  }
}
