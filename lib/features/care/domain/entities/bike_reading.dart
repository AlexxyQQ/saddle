import 'package:freezed_annotation/freezed_annotation.dart';

part 'bike_reading.freezed.dart';

@freezed
abstract class BikeReading with _$BikeReading {
  const factory BikeReading({
    required int t,
    int? odometerTenths,
    int? fuelBars,
  }) = _BikeReading;
}
