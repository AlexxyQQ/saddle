import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/vehicle_model.dart';
import 'range_estimate.dart';

part 'vehicle_telemetry.freezed.dart';

@freezed
abstract class VehicleTelemetry with _$VehicleTelemetry {
  const VehicleTelemetry._();

  const factory VehicleTelemetry({
    int? speedKmh,
    int? odometerTenths,
    int? fuelLevel,
    int? fuelStep,
    int? averageSpeedKmh,
    int? topSpeedKmh,
    int? tripTenths,
    int? rpm,
    int? switchStatus,
    int? averageEconomyKmpl,
    int? instantEconomy,
    int? rangeKm,
    RangeEstimate? rangeEstimate,
    int? serviceReminder,
    int? softwareVersion,
    int? milCode,
    int? vehicleModelCode,
    int? turnIndicators,
    int? engineLoad,
    int? intakeTemp,
    int? engineTemp,
    int? batteryVoltage,
    int? engineRunTime,
    int? gear,
    int? rideMode,
    int? leanAngle,
    int? lapNumber,
    int? evBatteryPercent,
    int? tripA,
    int? tripB,
    int? raceBestLapCs,
    int? raceTopSpeedKmh,
    int? raceAverageKmh,
    int? raceZeroTo60Tenths,
    int? raceLapTenths,
  }) = _VehicleTelemetry;

  double? get odometerKm {
    final tenths = odometerTenths;
    return tenths == null ? null : tenths / 10;
  }

  double? get tripKm {
    final tenths = tripTenths;
    return tenths == null ? null : tenths / 10;
  }

  bool get hasHealth => [
    rpm,
    batteryVoltage,
    engineTemp,
    instantEconomy,
    serviceReminder,
    milCode,
    turnIndicators,
  ].any((value) => value != null);

  int? fuelGauge({required VehicleModel model, int? bars}) {
    final step = fuelStep;
    return step == null ? null : model.gaugeBars(step: step, bars: bars);
  }

  int? fuelPercent({required VehicleModel model}) {
    final level = fuelLevel;
    return model.fuelPercent && level != null && level >= 0 && level <= 100
        ? level
        : null;
  }

  VehicleTelemetry merge({required VehicleTelemetry next}) => VehicleTelemetry(
    speedKmh: next.speedKmh ?? speedKmh,
    odometerTenths: next.odometerTenths ?? odometerTenths,
    fuelLevel: next.fuelLevel ?? fuelLevel,
    fuelStep: next.fuelStep ?? fuelStep,
    averageSpeedKmh: next.averageSpeedKmh ?? averageSpeedKmh,
    topSpeedKmh: next.topSpeedKmh ?? topSpeedKmh,
    tripTenths: next.tripTenths ?? tripTenths,
    rpm: next.rpm ?? rpm,
    switchStatus: next.switchStatus ?? switchStatus,
    averageEconomyKmpl: next.averageEconomyKmpl ?? averageEconomyKmpl,
    instantEconomy: next.instantEconomy ?? instantEconomy,
    rangeKm: next.rangeKm ?? rangeKm,
    rangeEstimate: next.rangeEstimate,
    serviceReminder: next.serviceReminder ?? serviceReminder,
    softwareVersion: next.softwareVersion ?? softwareVersion,
    milCode: next.milCode ?? milCode,
    vehicleModelCode: next.vehicleModelCode ?? vehicleModelCode,
    turnIndicators: next.turnIndicators ?? turnIndicators,
    engineLoad: next.engineLoad ?? engineLoad,
    intakeTemp: next.intakeTemp ?? intakeTemp,
    engineTemp: next.engineTemp ?? engineTemp,
    batteryVoltage: next.batteryVoltage ?? batteryVoltage,
    engineRunTime: next.engineRunTime ?? engineRunTime,
    gear: next.gear ?? gear,
    rideMode: next.rideMode ?? rideMode,
    leanAngle: next.leanAngle ?? leanAngle,
    lapNumber: next.lapNumber ?? lapNumber,
    evBatteryPercent: next.evBatteryPercent ?? evBatteryPercent,
    tripA: next.tripA ?? tripA,
    tripB: next.tripB ?? tripB,
    raceBestLapCs: next.raceBestLapCs ?? raceBestLapCs,
    raceTopSpeedKmh: next.raceTopSpeedKmh ?? raceTopSpeedKmh,
    raceAverageKmh: next.raceAverageKmh ?? raceAverageKmh,
    raceZeroTo60Tenths: next.raceZeroTo60Tenths ?? raceZeroTo60Tenths,
    raceLapTenths: next.raceLapTenths ?? raceLapTenths,
  );
}
