import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../../../core/services/vehicle/domain/entities/tyre_reading.dart';
import '../../formatters/vehicle_status_format.dart';
import 'status_metric_grid.dart';

class TyreWheelReadings extends StatelessWidget {
  const TyreWheelReadings({
    required this.idKey,
    required this.title,
    required this.reading,
    super.key,
  });

  final String idKey;
  final String title;
  final TyreReading reading;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: SaddleSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: SaddleSpacing.sm,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: t.bodyStrong.copyWith(color: c.ink)),
          ),
          StatusMetricGrid(
            children: [
              SaddleMetricTile(
                key: Key('vehicle_status_tyre_${idKey}_pressure'),
                label: LocaleKeys.features_vehicleStatus_tyres_pressure.tr(),
                valueText: VehicleStatusFormat.decimal(value: reading.pressure),
                size: SaddleMetricSize.compact,
              ),
              SaddleMetricTile(
                key: Key('vehicle_status_tyre_${idKey}_temperature'),
                label: LocaleKeys.features_vehicleStatus_tyres_temperature.tr(),
                valueText: '${reading.temperatureC}',
                unit: LocaleKeys.features_vehicleStatus_units_celsius.tr(),
                size: SaddleMetricSize.compact,
              ),
              SaddleMetricTile(
                key: Key('vehicle_status_tyre_${idKey}_battery'),
                label: LocaleKeys.features_vehicleStatus_tyres_sensorBattery
                    .tr(),
                valueText: VehicleStatusFormat.decimal(
                  value: reading.batteryVolts,
                ),
                unit: LocaleKeys.features_vehicleStatus_units_volts.tr(),
                size: SaddleMetricSize.compact,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
