import 'package:freezed_annotation/freezed_annotation.dart';

part 'tyre_reading.freezed.dart';

@freezed
abstract class TyreReading with _$TyreReading {
  const TyreReading._();

  const factory TyreReading({
    required int pressureTenths,
    required int temperatureRaw,
    required int batteryRaw,
  }) = _TyreReading;

  static const int temperatureOffset = 40;

  double get pressure => pressureTenths / 10;

  int get temperatureC => temperatureRaw - temperatureOffset;

  double get batteryVolts => batteryRaw / 10;
}
