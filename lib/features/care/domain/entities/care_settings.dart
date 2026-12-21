import 'package:freezed_annotation/freezed_annotation.dart';

part 'care_settings.freezed.dart';

@freezed
abstract class CareSettings with _$CareSettings {
  const CareSettings._();

  const factory CareSettings({
    @Default(true) bool refuelDetect,
    @Default(true) bool lowFuelAlert,
    @Default(CareSettings.defaultLowFuelKm) int lowFuelKm,
    @Default(true) bool reminders,
  }) = _CareSettings;

  static const int defaultLowFuelKm = 25;
  static const int minLowFuelKm = 10;
  static const int maxLowFuelKm = 60;

  int get clampedLowFuelKm => lowFuelKm.clamp(minLowFuelKm, maxLowFuelKm);
}
