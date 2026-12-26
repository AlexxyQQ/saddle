import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_family.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../enums/status_view.dart';
import '../helpers/vehicle_model_status.dart';
import 'health_readings.dart';
import 'lap_record.dart';
import 'live_readings.dart';
import 'track_readings.dart';
import 'track_records.dart';
import 'trip_readings.dart';
import 'tyre_status.dart';

part 'vehicle_status.freezed.dart';

@freezed
abstract class VehicleStatus with _$VehicleStatus {
  const VehicleStatus._();

  const factory VehicleStatus({
    required VehicleModel model,
    required VehicleLinkStatus link,
    required VehicleTelemetry telemetry,
    @Default(<LapRecord>[]) List<LapRecord> laps,
    @Default(TrackRecords()) TrackRecords records,
    int? maxLeanAngle,
  }) = _VehicleStatus;

  static const int _decivoltsPerVolt = 10;

  LiveReadings? get live {
    if (!model.reportsStatus) {
      return null;
    }
    final caps = model.capabilities;
    final readings = LiveReadings(
      speedKmh: telemetry.speedKmh,
      rpm: telemetry.rpm,
      gear: caps.gear ? telemetry.gear : null,
      rideMode: caps.rideMode ? telemetry.rideMode : null,
      throttlePercent: telemetry.throttlePercent(model: model),
      leanAngle: caps.leanAngle ? telemetry.leanAngle : null,
      maxLeanAngle: caps.leanAngle ? maxLeanAngle : null,
      instantMileage: telemetry.instantMileage ?? telemetry.instantEconomy,
      averageMileage: telemetry.averageEconomyKmpl,
    );
    return readings.hasData ? readings : null;
  }

  HealthReadings? get health {
    if (!model.reportsStatus) {
      return null;
    }
    final volts = telemetry.batteryVoltage;
    final runTime = telemetry.engineRunTime;
    final readings = HealthReadings(
      warnings: model.capabilities.warningLamps ? telemetry.warnings : null,
      serviceReminder: telemetry.serviceReminder,
      milCode: telemetry.milCode,
      engineTempC: telemetry.engineTemp ?? telemetry.clusterEngineTempC,
      intakeTempC: model.family == VehicleFamily.smartXonnect
          ? null
          : telemetry.intakeTemp,
      batteryVolts: volts == null ? null : volts / _decivoltsPerVolt,
      engineLoad: telemetry.engineLoad,
      engineRunTime: runTime == null ? null : Duration(seconds: runTime),
    );
    return readings.hasData ? readings : null;
  }

  TyreStatus? get tyres {
    if (!model.reportsStatus || !model.capabilities.tyrePressure) {
      return null;
    }
    final status = TyreStatus(
      front: telemetry.frontTyre,
      rear: telemetry.rearTyre,
    );
    return status.hasData ? status : null;
  }

  TripReadings? get trips {
    if (!model.reportsStatus) {
      return null;
    }
    final readings = TripReadings(
      tripKm: telemetry.tripKm,
      tripA: telemetry.tripA,
      tripB: telemetry.tripB,
      averageSpeedKmh: telemetry.averageSpeedKmh,
      topSpeedKmh: telemetry.topSpeedKmh,
      tripDistanceKm: telemetry.tripDistanceKm,
      tripTime: telemetry.tripTime,
      tripFuel: telemetry.tripFuel,
      tripMileage: telemetry.tripMileage,
    );
    return readings.hasData ? readings : null;
  }

  TrackReadings? get track {
    if (!model.reportsStatus || !model.hasTrackData) {
      return null;
    }
    final bestLap = telemetry.raceBestLapCs;
    final readings = TrackReadings(
      zeroToSixtyTenths: _positive(
        telemetry.zeroToSixtyTenths ?? telemetry.raceZeroTo60Tenths,
      ),
      bestLapCs: _positive(bestLap),
      raceTopSpeedKmh: telemetry.raceTopSpeedKmh,
      raceAverageKmh: telemetry.raceAverageKmh,
      laps: laps,
      records: records,
      hasLapList: model.hasLapList,
    );
    return readings.hasData || !records.isEmpty ? readings : null;
  }

  bool get hasData =>
      live != null ||
      health != null ||
      tyres != null ||
      trips != null ||
      (track?.hasData ?? false);

  StatusView get view {
    if (!model.reportsStatus) {
      return StatusView.unsupported;
    }
    final known = hasData;
    if (link.isConnected) {
      return known ? StatusView.live : StatusView.waiting;
    }
    return known ? StatusView.lastKnown : StatusView.unavailable;
  }

  static int? _positive(int? value) =>
      value == null || value <= 0 ? null : value;
}
