import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/distance_source.dart';

part 'ride_summary.freezed.dart';

@freezed
abstract class RideSummary with _$RideSummary {
  const RideSummary._();

  const factory RideSummary({
    required int start,
    required int end,
    required int distanceM,
    required int durationS,
    required int movingS,
    required int maxSpeedKmh,
    required double avgMovingSpeedKmh,
    required List<int> speedBandS,
    required List<int> hourS,
    double? avgEconomy,
    int? fuelUsed,
    int? odometerStartTenths,
    int? odometerEndTenths,
    @Default(0) int mapsM,
    @Default(0) int odometerM,
    @Default(0) int speedM,
    @Default(0) int navigatedS,
    @Default(0) int gpsM,
  }) = _RideSummary;

  double get distanceKm => distanceM / 1000;

  DistanceSource get source {
    if (gpsM > 0 && gpsM == distanceM) {
      return DistanceSource.gps;
    }
    if (mapsM == 0 && odometerM == 0 && speedM == 0) {
      final from = odometerStartTenths;
      final to = odometerEndTenths;
      return from != null && to != null && to > from
          ? DistanceSource.odometer
          : DistanceSource.speed;
    }
    if (mapsM >= odometerM && mapsM >= speedM) {
      return DistanceSource.maps;
    }
    return odometerM >= speedM ? DistanceSource.odometer : DistanceSource.speed;
  }
}
