import 'package:freezed_annotation/freezed_annotation.dart';

import 'lap_record.dart';
import 'track_records.dart';

part 'track_readings.freezed.dart';

@freezed
abstract class TrackReadings with _$TrackReadings {
  const TrackReadings._();

  const factory TrackReadings({
    int? zeroToSixtyTenths,
    int? bestLapCs,
    int? raceTopSpeedKmh,
    int? raceAverageKmh,
    @Default(<LapRecord>[]) List<LapRecord> laps,
    @Default(TrackRecords()) TrackRecords records,
    @Default(false) bool hasLapList,
  }) = _TrackReadings;

  LapRecord? get lastLap => laps.lastOrNull;

  double? get zeroToSixtySeconds {
    final tenths = zeroToSixtyTenths;
    return tenths == null ? null : tenths / 10;
  }

  bool get hasData =>
      zeroToSixtyTenths != null ||
      bestLapCs != null ||
      raceTopSpeedKmh != null ||
      raceAverageKmh != null ||
      laps.isNotEmpty;
}
