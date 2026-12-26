import 'package:freezed_annotation/freezed_annotation.dart';

part 'live_readings.freezed.dart';

@freezed
abstract class LiveReadings with _$LiveReadings {
  const LiveReadings._();

  const factory LiveReadings({
    int? speedKmh,
    int? rpm,
    int? gear,
    int? rideMode,
    double? throttlePercent,
    int? leanAngle,
    int? maxLeanAngle,
    int? instantMileage,
    int? averageMileage,
  }) = _LiveReadings;

  bool get hasData =>
      speedKmh != null ||
      rpm != null ||
      gear != null ||
      rideMode != null ||
      throttlePercent != null ||
      leanAngle != null ||
      instantMileage != null ||
      averageMileage != null;
}
