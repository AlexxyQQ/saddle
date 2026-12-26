import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/trip_readings.dart';
import '../../bloc/vehicle_status_bloc.dart';
import '../../formatters/vehicle_status_format.dart';
import 'status_metric_grid.dart';
import 'status_note.dart';
import 'status_section_card.dart';

class TripsSection extends StatelessWidget {
  const TripsSection({super.key});

  static const String _id = 'trips';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocSelector<VehicleStatusBloc, VehicleStatusState, TripReadings?>(
      selector: (state) => state.trips,
      builder: (context, trips) {
        if (trips == null) {
          return const SizedBox.shrink();
        }
        final km = LocaleKeys.features_vehicleStatus_units_km.tr();
        final kmh = LocaleKeys.features_vehicleStatus_units_kmh.tr();
        final meter = trips.tripKm;
        final a = trips.tripA;
        final b = trips.tripB;
        final average = trips.averageSpeedKmh;
        final top = trips.topSpeedKmh;
        final distance = trips.tripDistanceKm;
        final time = trips.tripTime;
        final fuel = trips.tripFuel;
        final mileage = trips.tripMileage;
        return StatusSectionCard(
          identifier: _id,
          title: LocaleKeys.features_vehicleStatus_trips_title.tr(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              StatusMetricGrid(
                children: [
                  if (meter != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_trip_meter'),
                      label: LocaleKeys.features_vehicleStatus_trips_meter.tr(),
                      valueText: VehicleStatusFormat.decimal(value: meter),
                      unit: km,
                      size: SaddleMetricSize.compact,
                    ),
                  if (a != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_trip_a'),
                      label: LocaleKeys.features_vehicleStatus_trips_a.tr(),
                      valueText: '$a',
                      unit: km,
                      size: SaddleMetricSize.compact,
                    ),
                  if (b != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_trip_b'),
                      label: LocaleKeys.features_vehicleStatus_trips_b.tr(),
                      valueText: '$b',
                      unit: km,
                      size: SaddleMetricSize.compact,
                    ),
                  if (distance != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_trip_distance'),
                      label: LocaleKeys.features_vehicleStatus_trips_distance
                          .tr(),
                      valueText: VehicleStatusFormat.decimal(value: distance),
                      unit: km,
                      size: SaddleMetricSize.compact,
                    ),
                  if (time != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_trip_time'),
                      label: LocaleKeys.features_vehicleStatus_trips_time.tr(),
                      valueText: VehicleStatusFormat.duration(value: time),
                      size: SaddleMetricSize.compact,
                    ),
                  if (average != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_average_speed'),
                      label: LocaleKeys.features_vehicleStatus_trips_average
                          .tr(),
                      valueText: '$average',
                      unit: kmh,
                      size: SaddleMetricSize.compact,
                    ),
                  if (top != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_top_speed'),
                      label: LocaleKeys.features_vehicleStatus_trips_top.tr(),
                      valueText: '$top',
                      unit: kmh,
                      size: SaddleMetricSize.compact,
                    ),
                  if (fuel != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_trip_fuel'),
                      label: LocaleKeys.features_vehicleStatus_trips_fuel.tr(),
                      valueText: VehicleStatusFormat.decimal(value: fuel),
                      size: SaddleMetricSize.compact,
                    ),
                  if (mileage != null)
                    SaddleMetricTile(
                      key: const Key('vehicle_status_trip_mileage'),
                      label: LocaleKeys.features_vehicleStatus_trips_mileage
                          .tr(),
                      valueText: '$mileage',
                      size: SaddleMetricSize.compact,
                    ),
                ],
              ),
              if (trips.hasFuelFigures)
                StatusNote(
                  text: LocaleKeys.features_vehicleStatus_trips_unitNote.tr(),
                ),
            ],
          ),
        );
      },
    );
  }
}
