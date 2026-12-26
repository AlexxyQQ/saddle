import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/track_readings.dart';
import '../../bloc/vehicle_status_bloc.dart';
import '../../formatters/vehicle_status_format.dart';
import 'lap_list.dart';
import 'status_metric_grid.dart';
import 'status_section_card.dart';

class TrackSection extends StatelessWidget {
  const TrackSection({super.key});

  static const String _id = 'track';

  @override
  Widget build(BuildContext context) {
    Localizations.localeOf(context);
    return BlocSelector<VehicleStatusBloc, VehicleStatusState, TrackReadings?>(
      selector: (state) => state.track,
      builder: (context, track) {
        if (track == null) {
          return const SizedBox.shrink();
        }
        final t = SaddleType.of(context);
        final c = SaddleColors.of(context);
        final kmh = LocaleKeys.features_vehicleStatus_units_kmh.tr();
        final seconds = LocaleKeys.features_vehicleStatus_units_seconds.tr();
        final zero = track.zeroToSixtySeconds;
        final last = track.lastLap;
        final best = track.bestLapCs;
        final top = track.raceTopSpeedKmh;
        final average = track.raceAverageKmh;
        final records = track.records;
        final bestSaved = records.bestLapCs;
        final zeroSaved = records.bestZeroToSixtyTenths;
        final topSaved = records.topSpeedKmh;
        return StatusSectionCard(
          identifier: _id,
          title: LocaleKeys.features_vehicleStatus_track_title.tr(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: SaddleSpacing.lg,
            children: [
              if (track.hasData)
                StatusMetricGrid(
                  children: [
                    if (zero != null)
                      SaddleMetricTile(
                        key: const Key('vehicle_status_zero_to_sixty'),
                        label: LocaleKeys
                            .features_vehicleStatus_track_zeroToSixty
                            .tr(),
                        valueText: VehicleStatusFormat.decimal(value: zero),
                        unit: seconds,
                        size: SaddleMetricSize.compact,
                      ),
                    if (last != null)
                      SaddleMetricTile(
                        key: const Key('vehicle_status_last_lap'),
                        label: LocaleKeys.features_vehicleStatus_track_lastLap
                            .tr(),
                        valueText: VehicleStatusFormat.lap(timeCs: last.timeCs),
                        size: SaddleMetricSize.compact,
                      ),
                    if (best != null)
                      SaddleMetricTile(
                        key: const Key('vehicle_status_best_lap'),
                        label: LocaleKeys.features_vehicleStatus_track_bestLap
                            .tr(),
                        valueText: VehicleStatusFormat.lap(timeCs: best),
                        size: SaddleMetricSize.compact,
                      ),
                    if (top != null)
                      SaddleMetricTile(
                        key: const Key('vehicle_status_race_top'),
                        label: LocaleKeys.features_vehicleStatus_track_raceTop
                            .tr(),
                        valueText: '$top',
                        unit: kmh,
                        size: SaddleMetricSize.compact,
                      ),
                    if (average != null)
                      SaddleMetricTile(
                        key: const Key('vehicle_status_race_average'),
                        label: LocaleKeys
                            .features_vehicleStatus_track_raceAverage
                            .tr(),
                        valueText: '$average',
                        unit: kmh,
                        size: SaddleMetricSize.compact,
                      ),
                  ],
                ),
              if (!records.isEmpty)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: SaddleSpacing.sm,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        LocaleKeys.features_vehicleStatus_track_personalBests
                            .tr(),
                        style: t.bodyStrong.copyWith(color: c.ink),
                      ),
                    ),
                    Text(
                      LocaleKeys.features_vehicleStatus_track_personalBestsHint
                          .tr(),
                      style: t.caption.copyWith(color: c.inkSecondary),
                    ),
                    StatusMetricGrid(
                      children: [
                        if (bestSaved != null)
                          SaddleMetricTile(
                            key: const Key('vehicle_status_record_lap'),
                            label: LocaleKeys
                                .features_vehicleStatus_track_bestLap
                                .tr(),
                            valueText: VehicleStatusFormat.lap(
                              timeCs: bestSaved,
                            ),
                            size: SaddleMetricSize.compact,
                          ),
                        if (zeroSaved != null)
                          SaddleMetricTile(
                            key: const Key('vehicle_status_record_zero'),
                            label: LocaleKeys
                                .features_vehicleStatus_track_zeroToSixty
                                .tr(),
                            valueText: VehicleStatusFormat.decimal(
                              value: zeroSaved / 10,
                            ),
                            unit: seconds,
                            size: SaddleMetricSize.compact,
                          ),
                        if (topSaved != null)
                          SaddleMetricTile(
                            key: const Key('vehicle_status_record_top'),
                            label: LocaleKeys
                                .features_vehicleStatus_track_raceTop
                                .tr(),
                            valueText: '$topSaved',
                            unit: kmh,
                            size: SaddleMetricSize.compact,
                          ),
                      ],
                    ),
                  ],
                ),
              if (track.hasLapList) LapList(laps: track.laps),
            ],
          ),
        );
      },
    );
  }
}
