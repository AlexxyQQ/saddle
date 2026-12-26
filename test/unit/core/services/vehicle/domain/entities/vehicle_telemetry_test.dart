import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/tyre_reading.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/lap_trigger.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_warning.dart';

void main() {
  const empty = VehicleTelemetry();

  test('nothing is derived from missing values', () {
    expect(empty.zeroToSixtySeconds, isNull);
    expect(empty.throttlePercent(model: VehicleModel.raider), isNull);
    expect(empty.accelerationLevel, isNull);
    expect(empty.tripDistanceKm, isNull);
    expect(empty.tripFuel, isNull);
    expect(empty.tripTime, isNull);
    expect(empty.lapTime, isNull);
    expect(empty.clusterEngineTempC, isNull);
    expect(empty.hasWarning(warning: VehicleWarning.sideStand), isFalse);
  });

  test('unit scaling lives in the getters', () {
    const t = VehicleTelemetry(
      zeroToSixtyTenths: 42,
      throttleRaw: 90,
      accelerationCode: 4,
      tripDistanceTenths: 123,
      tripFuelTenths: 7,
      tripTimeMinutes: 75,
      lapTimeCs: 6150,
      clusterEngineTempRaw: 100,
    );
    expect(t.zeroToSixtySeconds, 4.2);
    expect(t.throttlePercent(model: VehicleModel.raider), 45);
    expect(t.throttlePercent(model: VehicleModel.apacheRr310), 90);
    expect(t.accelerationLevel, 2);
    expect(t.tripDistanceKm, 12.3);
    expect(t.tripFuel, 0.7);
    expect(t.tripTime, const Duration(hours: 1, minutes: 15));
    expect(t.lapTime, const Duration(seconds: 61, milliseconds: 500));
    expect(t.clusterEngineTempC, 75);
  });

  test('tyre readings scale pressure, temperature and battery', () {
    const reading = TyreReading(
      pressureTenths: 321,
      temperatureRaw: 70,
      batteryRaw: 28,
    );
    expect(reading.pressure, 32.1);
    expect(reading.temperatureC, 30);
    expect(reading.batteryVolts, 2.8);
  });

  test('a lap trigger is read from its code only', () {
    expect(LapTrigger.fromCode(code: 1), LapTrigger.start);
    expect(LapTrigger.fromCode(code: 2), LapTrigger.stop);
    expect(LapTrigger.fromCode(code: 0), isNull);
    expect(LapTrigger.fromCode(code: null), isNull);
  });

  test('merge keeps what the next sample does not carry', () {
    const first = VehicleTelemetry(
      frontTyre: TyreReading(
        pressureTenths: 300,
        temperatureRaw: 60,
        batteryRaw: 30,
      ),
      warnings: {VehicleWarning.sideStand},
      torque: 12,
      lapTrigger: LapTrigger.start,
      clusterBatteryRaw: 120,
    );
    const next = VehicleTelemetry(
      torque: 14,
      warnings: <VehicleWarning>{},
      rearTyre: TyreReading(
        pressureTenths: 280,
        temperatureRaw: 61,
        batteryRaw: 29,
      ),
    );
    final merged = first.merge(next: next);
    expect(merged.frontTyre, first.frontTyre);
    expect(merged.rearTyre, next.rearTyre);
    expect(merged.torque, 14);
    expect(merged.warnings, isEmpty);
    expect(merged.lapTrigger, LapTrigger.start);
    expect(merged.clusterBatteryRaw, 120);
  });
}
