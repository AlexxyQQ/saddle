import 'package:freezed_annotation/freezed_annotation.dart';

part 'trip_readings.freezed.dart';

@freezed
abstract class TripReadings with _$TripReadings {
  const TripReadings._();

  const factory TripReadings({
    double? tripKm,
    int? tripA,
    int? tripB,
    int? averageSpeedKmh,
    int? topSpeedKmh,
    double? tripDistanceKm,
    Duration? tripTime,
    double? tripFuel,
    int? tripMileage,
  }) = _TripReadings;

  bool get hasFuelFigures => tripFuel != null || tripMileage != null;

  bool get hasData =>
      tripKm != null ||
      tripA != null ||
      tripB != null ||
      averageSpeedKmh != null ||
      topSpeedKmh != null ||
      tripDistanceKm != null ||
      tripTime != null ||
      hasFuelFigures;
}
