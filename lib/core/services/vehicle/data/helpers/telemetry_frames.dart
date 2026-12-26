import '../../domain/entities/vehicle_telemetry.dart';
import '../../domain/enums/lap_trigger.dart';
import '../../domain/enums/vehicle_family.dart';
import '../../domain/enums/vehicle_model.dart';
import 'frame_ids.dart';
import 'tyre_frames.dart';
import 'warning_frames.dart';

abstract final class TelemetryFrames {
  static VehicleTelemetry merge({
    required VehicleTelemetry current,
    required List<int> frame,
    required VehicleModel model,
  }) {
    final next = _extras(
      current: _merge(
        current: current,
        frame: frame,
        family: model.family,
        model: model,
      ),
      frame: frame,
      model: model,
    );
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
    required VehicleModel model,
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
    int? lapTime() =>
        frame.length > 4 ? u8(2)! * 6000 + u8(3)! * 100 + u8(4)! : null;
    final t = current;
    final did = frame[1] & 0xFF;
    if (family == VehicleFamily.ronin) {
      switch (did) {
        case FrameIds.speedometer2:
          final base = _merge(
            current: t,
            frame: frame,
            family: VehicleFamily.n360,
            model: model,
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
            model: model,
          );
          return base.copyWith(
            rideMode: _apacheRideMode(u8(17)) ?? base.rideMode,
          );
        case FrameIds.apacheLean:
          return t.copyWith(
            leanAngle: u8(2) ?? t.leanAngle,
            rangeKm: be(3, 2) ?? t.rangeKm,
          );
        case FrameIds.raceStats:
          return t.copyWith(
            raceBestLapCs: lap() ?? t.raceBestLapCs,
            lapNumber: u8(5) ?? t.lapNumber,
            lapTimeCs: lapTime() ?? t.lapTimeCs,
            bestLapNumber: u8(9) ?? t.bestLapNumber,
            lapTrigger: LapTrigger.fromCode(code: u8(10)) ?? t.lapTrigger,
          );
        case FrameIds.speedometer3 when model.isOldStackApache:
          return t.copyWith(
            tripA: _tenths(be(5, 2)) ?? t.tripA,
            rangeKm: be(11, 2) ?? t.rangeKm,
          );
        case FrameIds.speedometer1:
          return _merge(
            current: t,
            frame: frame,
            family: VehicleFamily.n360,
            model: model,
          );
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
            model: model,
          );
          return base.copyWith(
            gear:
                (model.family == VehicleFamily.n360 ? _low(u8(5)) : u8(5)) ??
                base.gear,
          );
        case FrameIds.speedometer3:
          return t.copyWith(
            tripA: _tenths(be(5, 2)) ?? t.tripA,
            rangeKm: be(11, 2) ?? t.rangeKm,
          );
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
        intakeTemp: _intake(raw: u8(7), family: family) ?? t.intakeTemp,
        engineTemp: _minusForty(u8(8)) ?? t.engineTemp,
        batteryVoltage: u8(11) ?? t.batteryVoltage,
        engineRunTime: be(12, 2) ?? t.engineRunTime,
      ),
      _ => t,
    };
  }

  static VehicleTelemetry _extras({
    required VehicleTelemetry current,
    required List<int> frame,
    required VehicleModel model,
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

    final t = current;
    final family = model.family;
    final jupiterLayout =
        family == VehicleFamily.jupiter ||
        family == VehicleFamily.ntorq ||
        family == VehicleFamily.smartXonnect;
    final tftLayout =
        family == VehicleFamily.n360 ||
        family == VehicleFamily.ronin ||
        family == VehicleFamily.apache;
    switch (frame[1] & 0xFF) {
      case FrameIds.speedometer1 when jupiterLayout:
        final zeroToSixty = u8(13);
        return t.copyWith(
          throttleRaw: u8(10) ?? t.throttleRaw,
          zeroToSixtyTenths:
              zeroToSixty != null && zeroToSixty <= maxZeroToSixty
              ? zeroToSixty
              : t.zeroToSixtyTenths,
        );
      case FrameIds.speedometer1 when tftLayout:
        return t.copyWith(
          throttleRaw: u8(10) ?? t.throttleRaw,
          zeroToSixtyTenths: u8(12) ?? t.zeroToSixtyTenths,
          instantMileage: u8(8) ?? t.instantMileage,
        );
      case FrameIds.speedometer2 when tftLayout:
        return t.copyWith(
          warnings:
              WarningFrames.decode(frame: frame, model: model) ?? t.warnings,
          gear: model.isOldStackApache ? _low(u8(5)) ?? t.gear : t.gear,
          clusterBatteryRaw: model.isApache310
              ? u8(6) ?? t.clusterBatteryRaw
              : t.clusterBatteryRaw,
          clusterEngineTempRaw: model.isApache310
              ? u8(13) ?? t.clusterEngineTempRaw
              : t.clusterEngineTempRaw,
        );
      case FrameIds.apacheLean when tftLayout:
        final hours = u8(10);
        final minutes = u8(11);
        return t.copyWith(
          leanAngle: u8(2) ?? t.leanAngle,
          rangeKm: be(3, 2) ?? t.rangeKm,
          wheelieAngle: u8(5) ?? t.wheelieAngle,
          accelerationCode: u8(6) ?? t.accelerationCode,
          torque: u8(7) ?? t.torque,
          tripDistanceTenths: be(8, 2) ?? t.tripDistanceTenths,
          tripTimeMinutes: hours == null || minutes == null
              ? t.tripTimeMinutes
              : hours * 60 + minutes,
          tripMileage: u8(12) ?? t.tripMileage,
          tripFuelTenths: be(13, 2) ?? t.tripFuelTenths,
        );
      case FrameIds.tyrePressure:
        return TyreFrames.merge(current: t, frame: frame, model: model);
    }
    return t;
  }

  static const int maxZeroToSixty = 150;
  static const int temperatureOffset = 40;

  static int? _minusForty(int? raw) =>
      raw == null ? null : raw - temperatureOffset;

  static int? _intake({required int? raw, required VehicleFamily family}) =>
      family == VehicleFamily.smartXonnect ? raw : _minusForty(raw);

  static int? _apacheRideMode(int? raw) {
    final mode = _low(raw);
    if (mode == null) {
      return null;
    }
    return mode > maxRideMode ? 0 : mode;
  }

  static const int maxRideMode = 3;

  static int? _low(int? value) => value == null ? null : value & 0x0F;

  static int? _tenths(int? value) => value == null ? null : value ~/ 10;
}
