import '../../domain/entities/vehicle_telemetry.dart';
import '../../domain/enums/vehicle_family.dart';
import '../../domain/enums/vehicle_model.dart';
import 'frame_ids.dart';

abstract final class TelemetryFrames {
  static VehicleTelemetry merge({
    required VehicleTelemetry current,
    required List<int> frame,
    required VehicleModel model,
  }) {
    final next = _merge(current: current, frame: frame, family: model.family);
    if (identical(next, current) || next.fuelLevel == current.fuelLevel) {
      return next;
    }
    return next.copyWith(
      fuelStep: fuelStep(model: model, level: next.fuelLevel),
    );
  }

  static int? fuelStep({required VehicleModel model, required int? level}) {
    if (level == null || model.fuelPercent) {
      return null;
    }
    return model.family == VehicleFamily.jupiter ? level : level & 0x0F;
  }

  static VehicleTelemetry _merge({
    required VehicleTelemetry current,
    required List<int> frame,
    required VehicleFamily family,
  }) {
    if (frame.length < 3 || frame[0] & 0xFF != FrameIds.navStart) {
      return current;
    }
    int? u8(int index) => index < frame.length ? frame[index] & 0xFF : null;
    int? be(int from, int length) {
      if (frame.length < from + length) {
        return null;
      }
      var value = 0;
      for (var i = from; i < from + length; i++) {
        value = value << 8 | frame[i] & 0xFF;
      }
      return value;
    }

    int? lap() =>
        frame.length > 8 ? u8(6)! * 6000 + u8(7)! * 100 + u8(8)! : null;
    final t = current;
    final did = frame[1] & 0xFF;
    if (family == VehicleFamily.ronin) {
      switch (did) {
        case FrameIds.speedometer2:
          final base = _merge(
            current: t,
            frame: frame,
            family: VehicleFamily.n360,
          );
          return base.copyWith(
            gear: _low(u8(5)) ?? base.gear,
            rideMode: _low(u8(17)) ?? base.rideMode,
          );
        case FrameIds.speedometer3:
          return t.copyWith(
            tripA: _tenths(be(5, 2)) ?? t.tripA,
            tripB: _tenths(be(8, 2)) ?? t.tripB,
            rangeKm: be(11, 2) ?? t.rangeKm,
          );
      }
    }
    if (family == VehicleFamily.apache || family == VehicleFamily.ronin) {
      switch (did) {
        case FrameIds.speedometer2:
          final base = _merge(
            current: t,
            frame: frame,
            family: VehicleFamily.n360,
          );
          return base.copyWith(rideMode: u8(17) ?? base.rideMode);
        case FrameIds.apacheLean:
          return t.copyWith(
            leanAngle: u8(2) ?? t.leanAngle,
            rangeKm: be(3, 2) ?? t.rangeKm,
          );
        case FrameIds.raceStats:
          return t.copyWith(
            raceBestLapCs: lap() ?? t.raceBestLapCs,
            lapNumber: u8(5) ?? t.lapNumber,
          );
        case FrameIds.speedometer1:
          return _merge(current: t, frame: frame, family: VehicleFamily.n360);
      }
    }
    if (family == VehicleFamily.iqube) {
      switch (did) {
        case FrameIds.evBattery || FrameIds.evBatteryAlt:
          return t.copyWith(
            evBatteryPercent: u8(2) ?? t.evBatteryPercent,
            rangeKm: be(3, 2) ?? t.rangeKm,
          );
        case FrameIds.speedometer3:
          return t.copyWith(
            tripA: be(3, 2) ?? t.tripA,
            tripB: be(8, 2) ?? t.tripB,
          );
      }
    }
    if (family == VehicleFamily.n360) {
      switch (did) {
        case FrameIds.speedometer1:
          return t.copyWith(
            speedKmh: u8(2) ?? t.speedKmh,
            odometerTenths: be(3, 3) ?? t.odometerTenths,
            fuelLevel: u8(6) ?? t.fuelLevel,
            averageSpeedKmh: u8(7) ?? t.averageSpeedKmh,
            topSpeedKmh: u8(9) ?? t.topSpeedKmh,
            switchStatus: u8(11) ?? t.switchStatus,
            averageEconomyKmpl: u8(13) ?? t.averageEconomyKmpl,
            tripTenths: be(14, 2) ?? t.tripTenths,
            rpm: be(16, 2) ?? t.rpm,
          );
        case FrameIds.speedometer2:
          final base = _merge(
            current: t,
            frame: frame,
            family: VehicleFamily.jupiter,
          );
          return base.copyWith(gear: u8(5) ?? base.gear);
      }
    }
    return switch (did) {
      FrameIds.speedometer1 => t.copyWith(
        speedKmh: u8(2) ?? t.speedKmh,
        odometerTenths: be(3, 3) ?? t.odometerTenths,
        fuelLevel: u8(6) ?? t.fuelLevel,
        averageSpeedKmh: u8(7) ?? t.averageSpeedKmh,
        topSpeedKmh: u8(9) ?? t.topSpeedKmh,
        switchStatus: u8(12) ?? t.switchStatus,
        tripTenths: be(14, 3) ?? t.tripTenths,
        rpm: be(17, 2) ?? t.rpm,
      ),
      FrameIds.raceStats => t.copyWith(
        raceBestLapCs: lap() ?? t.raceBestLapCs,
        raceTopSpeedKmh: u8(10) ?? t.raceTopSpeedKmh,
        raceLapTenths: be(11, 3) ?? t.raceLapTenths,
        raceZeroTo60Tenths: u8(14) ?? t.raceZeroTo60Tenths,
        raceAverageKmh: u8(15) ?? t.raceAverageKmh,
      ),
      FrameIds.speedometer2 => t.copyWith(
        serviceReminder: u8(4) ?? t.serviceReminder,
        softwareVersion: u8(7) ?? t.softwareVersion,
        milCode: u8(8) ?? t.milCode,
        vehicleModelCode: u8(9) ?? t.vehicleModelCode,
        turnIndicators: u8(12) ?? t.turnIndicators,
      ),
      FrameIds.speedometer3 => t.copyWith(
        averageEconomyKmpl: u8(8) ?? t.averageEconomyKmpl,
        instantEconomy: u8(9) ?? t.instantEconomy,
        rangeKm: be(11, 2) ?? t.rangeKm,
      ),
      FrameIds.speedometer4 => t.copyWith(
        engineLoad: u8(2) ?? t.engineLoad,
        intakeTemp: u8(7) ?? t.intakeTemp,
        engineTemp: u8(8) ?? t.engineTemp,
        batteryVoltage: u8(11) ?? t.batteryVoltage,
        engineRunTime: be(12, 2) ?? t.engineRunTime,
      ),
      _ => t,
    };
  }

  static int? _low(int? value) => value == null ? null : value & 0x0F;

  static int? _tenths(int? value) => value == null ? null : value ~/ 10;
}
