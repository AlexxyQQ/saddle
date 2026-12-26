import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/lap_trigger.dart';
import '../enums/vehicle_model.dart';
import '../enums/vehicle_warning.dart';
import 'range_estimate.dart';
import 'tyre_reading.dart';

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
    TyreReading? frontTyre,
    TyreReading? rearTyre,
    Set<VehicleWarning>? warnings,
    int? zeroToSixtyTenths,
    int? throttleRaw,
    int? instantMileage,
    int? wheelieAngle,
    int? accelerationCode,
    int? torque,
    int? tripDistanceTenths,
    int? tripTimeMinutes,
    int? tripMileage,
    int? tripFuelTenths,
    int? lapTimeCs,
    int? bestLapNumber,
    LapTrigger? lapTrigger,
    int? clusterBatteryRaw,
    int? clusterEngineTempRaw,
  }) = _VehicleTelemetry;

  static const int maxAccelerationCode = 6;
  static const int accelerationOffset = 2;
  static const int clusterEngineTempOffset = 25;

  double? get odometerKm {
    final tenths = odometerTenths;
    return tenths == null ? null : tenths / 10;
  }

  double? get tripKm {
    final tenths = tripTenths;
    return tenths == null ? null : tenths / 10;
  }

  double? get zeroToSixtySeconds {
    final tenths = zeroToSixtyTenths;
    return tenths == null ? null : tenths / 10;
  }

  double? throttlePercent({required VehicleModel model}) {
    final raw = throttleRaw;
    final divisor = model.throttleDivisor;
    return raw == null || divisor == null ? null : raw / divisor;
  }

  int? get accelerationLevel {
    final code = accelerationCode;
    return code == null || code > maxAccelerationCode
        ? null
        : code - accelerationOffset;
  }

  double? get tripDistanceKm {
    final tenths = tripDistanceTenths;
    return tenths == null ? null : tenths / 10;
  }

  double? get tripFuel {
    final tenths = tripFuelTenths;
    return tenths == null ? null : tenths / 10;
  }

  Duration? get tripTime {
    final minutes = tripTimeMinutes;
    return minutes == null ? null : Duration(minutes: minutes);
  }

  Duration? get lapTime {
    final cs = lapTimeCs;
    return cs == null ? null : Duration(milliseconds: cs * 10);
  }

  int? get clusterEngineTempC {
    final raw = clusterEngineTempRaw;
    if (raw == null) {
      return null;
    }
    return raw <= clusterEngineTempOffset ? 0 : raw - clusterEngineTempOffset;
  }

  bool hasWarning({required VehicleWarning warning}) =>
      warnings?.contains(warning) ?? false;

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
    frontTyre: next.frontTyre ?? frontTyre,
    rearTyre: next.rearTyre ?? rearTyre,
    warnings: next.warnings ?? warnings,
    zeroToSixtyTenths: next.zeroToSixtyTenths ?? zeroToSixtyTenths,
    throttleRaw: next.throttleRaw ?? throttleRaw,
    instantMileage: next.instantMileage ?? instantMileage,
    wheelieAngle: next.wheelieAngle ?? wheelieAngle,
    accelerationCode: next.accelerationCode ?? accelerationCode,
    torque: next.torque ?? torque,
    tripDistanceTenths: next.tripDistanceTenths ?? tripDistanceTenths,
    tripTimeMinutes: next.tripTimeMinutes ?? tripTimeMinutes,
    tripMileage: next.tripMileage ?? tripMileage,
    tripFuelTenths: next.tripFuelTenths ?? tripFuelTenths,
    lapTimeCs: next.lapTimeCs ?? lapTimeCs,
    bestLapNumber: next.bestLapNumber ?? bestLapNumber,
    lapTrigger: next.lapTrigger ?? lapTrigger,
    clusterBatteryRaw: next.clusterBatteryRaw ?? clusterBatteryRaw,
    clusterEngineTempRaw: next.clusterEngineTempRaw ?? clusterEngineTempRaw,
  );
}
