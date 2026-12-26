import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/live_readings.dart';
import '../../bloc/vehicle_status_bloc.dart';
import '../../formatters/vehicle_status_format.dart';
import 'status_metric_grid.dart';
import 'status_section_card.dart';

class LiveSection extends StatelessWidget {
  const LiveSection({super.key});

  static const String _id = 'live';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocSelector<VehicleStatusBloc, VehicleStatusState, LiveReadings?>(
      selector: (state) => state.live,
      builder: (context, live) {
        if (live == null) {
          return const SizedBox.shrink();
        }
        final speed = live.speedKmh;
        final rpm = live.rpm;
        final gear = live.gear;
        final mode = live.rideMode;
        final throttle = live.throttlePercent;
        final lean = live.leanAngle;
        final maxLean = live.maxLeanAngle;
        final instant = live.instantMileage;
        final average = live.averageMileage;
        return StatusSectionCard(
          identifier: _id,
          title: LocaleKeys.features_vehicleStatus_live_title.tr(),
          child: StatusMetricGrid(
            children: [
              if (speed != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_speed'),
                  label: LocaleKeys.features_vehicleStatus_live_speed.tr(),
                  value: speed.toDouble(),
                  unit: LocaleKeys.features_vehicleStatus_units_kmh.tr(),
                  size: SaddleMetricSize.compact,
                ),
              if (rpm != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_rpm'),
                  label: LocaleKeys.features_vehicleStatus_live_rpm.tr(),
                  value: rpm.toDouble(),
                  unit: LocaleKeys.features_vehicleStatus_units_rpm.tr(),
                  size: SaddleMetricSize.compact,
                ),
              if (gear != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_gear'),
                  label: LocaleKeys.features_vehicleStatus_live_gear.tr(),
                  valueText: '$gear',
                  size: SaddleMetricSize.compact,
                ),
              if (mode != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_ride_mode'),
                  label: LocaleKeys.features_vehicleStatus_live_rideMode.tr(),
                  valueText: VehicleStatusFormat.rideMode(mode: mode),
                  size: SaddleMetricSize.compact,
                ),
              if (throttle != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_throttle'),
                  label: LocaleKeys.features_vehicleStatus_live_throttle.tr(),
                  valueText: VehicleStatusFormat.decimal(
                    value: throttle,
                    digits: 0,
                  ),
                  unit: LocaleKeys.features_vehicleStatus_units_percent.tr(),
                  size: SaddleMetricSize.compact,
                ),
              if (lean != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_lean'),
                  label: LocaleKeys.features_vehicleStatus_live_lean.tr(),
                  valueText: '$lean',
                  unit: LocaleKeys.features_vehicleStatus_units_degrees.tr(),
                  size: SaddleMetricSize.compact,
                ),
              if (maxLean != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_max_lean'),
                  label: LocaleKeys.features_vehicleStatus_live_maxLean.tr(),
                  valueText: '$maxLean',
                  unit: LocaleKeys.features_vehicleStatus_units_degrees.tr(),
                  size: SaddleMetricSize.compact,
                ),
              if (instant != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_instant_mileage'),
                  label: LocaleKeys.features_vehicleStatus_live_instantMileage
                      .tr(),
                  valueText: '$instant',
                  unit: LocaleKeys.features_vehicleStatus_units_kmpl.tr(),
                  size: SaddleMetricSize.compact,
                ),
              if (average != null)
                SaddleMetricTile(
                  key: const Key('vehicle_status_average_mileage'),
                  label: LocaleKeys.features_vehicleStatus_live_averageMileage
                      .tr(),
                  valueText: '$average',
                  unit: LocaleKeys.features_vehicleStatus_units_kmpl.tr(),
                  size: SaddleMetricSize.compact,
                ),
            ],
          ),
        );
      },
    );
  }
}
