import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_sample.freezed.dart';

@freezed
abstract class RideSample with _$RideSample {
  const factory RideSample({
    required int t,
    double? latitude,
    double? longitude,
    int? speedKmh,
    int? odometerTenths,
    int? tripTenths,
    int? fuel,
    int? rangeKm,
    int? rpm,
    int? instantEconomy,
    int? averageEconomy,
    int? navLeftM,
  }) = _RideSample;
}
