import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/telemetry_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/call_button.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  List<int> frame(String hex) =>
      hex.split(' ').map((s) => int.parse(s, radix: 16)).toList();

  VehicleTelemetry merge(
    String hex, {
    VehicleTelemetry current = const VehicleTelemetry(),
    VehicleModel model = VehicleModel.ntorqU812,
  }) =>
      TelemetryFrames.merge(current: current, frame: frame(hex), model: model);

  test('speedometer 1', () {
    final t = merge(
      '5a 10 3e 00 30 39 07 29 00 58 00 00 01 00 00 00 7b 1f 40 ff',
    );
    expect(t.speedKmh, 62);
    expect(t.odometerTenths, 12345);
    expect(t.odometerKm, closeTo(1234.5, 0.001));
    expect(t.fuelLevel, 7);
    expect(t.fuelStep, 7);
    expect(t.averageSpeedKmh, 41);
    expect(t.topSpeedKmh, 88);
    expect(t.switchStatus, 1);
    expect(t.tripTenths, 123);
    expect(t.tripKm, closeTo(12.3, 0.001));
    expect(t.rpm, 8000);
  });

  test('speedometer 2 and 3 merge without losing speed', () {
    final t = merge(
      '5a 19 00 00 00 00 00 00 34 30 00 00 b4 00 00 00 00 00 00 ff',
      current: merge(
        '5a 11 00 00 02 00 00 00 00 27 00 00 03 00 00 00 00 00 00 ff',
        current: const VehicleTelemetry(speedKmh: 30),
      ),
    );
    expect(t.speedKmh, 30);
    expect(t.serviceReminder, 2);
    expect(t.vehicleModelCode, 0x27);
    expect(t.turnIndicators, 3);
    expect(t.averageEconomyKmpl, 52);
    expect(t.instantEconomy, 48);
    expect(t.rangeKm, 180);
  });

  test('speedometer 2 diagnostics', () {
    final t = merge(
      '5a 11 00 00 00 00 00 0c 05 27 00 00 00 00 00 00 00 00 00 ff',
    );
    expect(t.softwareVersion, 12);
    expect(t.milCode, 5);
    expect(t.hasHealth, isTrue);
  });

  test('speedometer 4 health', () {
    final t = merge(
      '5a 18 23 00 00 00 00 2e 5a 00 00 7e 02 58 00 00 00 00 00 ff',
    );
    expect(t.engineLoad, 35);
    expect(t.intakeTemp, 0x2e - 40);
    expect(t.engineTemp, 0x5a - 40);
    expect(t.batteryVoltage, 126);
    expect(t.engineRunTime, 600);
    expect(t.hasHealth, isTrue);
    expect(const VehicleTelemetry().hasHealth, isFalse);
  });

  test('short and foreign frames are ignored', () {
    const t = VehicleTelemetry(speedKmh: 30);
    expect(identical(merge('5a 6b 01', current: t), t), isTrue);
    expect(identical(merge('5b 10 01 02', current: t), t), isTrue);
    final partial = merge('5a 10 28 00', current: t);
    expect(partial.speedKmh, 40);
    expect(partial.odometerTenths, isNull);
  });

  test('the rider odometer reads in tenths', () {
    final t = merge(
      '5a 10 00 00 06 b6 00 00 00 00 00 00 00 00 00 00 00 00 00 ff',
    );
    expect(t.odometerKm, closeTo(171.8, 0.001));
  });

  test('race stats from the SmartXonnect display', () {
    final t = merge(
      '5a 16 00 00 00 00 07 17 1e 00 45 00 00 96 96 23 00 00 00 ff',
      model: VehicleModel.ntorqSmartXonnect,
    );
    expect(t.raceBestLapCs, 7 * 6000 + 23 * 100 + 30);
    expect(t.raceTopSpeedKmh, 69);
    expect(t.raceLapTenths, 150);
    expect(t.raceZeroTo60Tenths, 150);
    expect(t.raceAverageKmh, 35);
  });

  test('fuel steps use the low nibble except on the Jupiter family', () {
    const hex = '5a 10 00 00 07 f5 35 00 00 00 09 69 00 00 00 00 00 00 00 ff';
    int? step(VehicleModel model) => merge(hex, model: model).fuelStep;
    expect(step(VehicleModel.ntorqSmartXonnect), 5);
    expect(step(VehicleModel.ntorqU716), 5);
    expect(step(VehicleModel.raider), 5);
    expect(step(VehicleModel.apacheU449), 5);
    expect(step(VehicleModel.ntorqU812), 0x35);
    expect(
      const VehicleTelemetry().fuelGauge(model: VehicleModel.ntorqU716),
      isNull,
    );
  });

  test('the fuel gauge tolerates one step past full', () {
    expect(
      [
        for (var i = 0; i <= 6; i++)
          VehicleTelemetry(
            fuelStep: i,
          ).fuelGauge(model: VehicleModel.ntorqSmartXonnect),
      ],
      [0, 1, 2, 3, 4, 5, 5],
    );
    expect(
      const VehicleTelemetry(
        fuelStep: 6,
      ).fuelGauge(model: VehicleModel.ntorqU716),
      6,
    );
    expect(
      const VehicleTelemetry(
        fuelStep: 6,
      ).fuelGauge(model: VehicleModel.ntorqSmartXonnect, bars: 6),
      6,
    );
    expect(
      const VehicleTelemetry(
        fuelStep: 0x35,
      ).fuelGauge(model: VehicleModel.ntorqU812),
      0,
    );
  });

  test('a fuel byte of 0x0F reads as an empty tank', () {
    const hex = '5a 10 00 00 07 f5 0f 00 00 00 09 69 00 00 00 00 00 00 00 ff';
    for (final model in [
      VehicleModel.ntorqSmartXonnect,
      VehicleModel.ntorqU812,
      VehicleModel.jupiterU279,
    ]) {
      expect(
        merge(hex, model: model).fuelGauge(model: model),
        0,
        reason: model.name,
      );
    }
  });

  test('the Raider gauge shows each step', () {
    final t = merge(
      '5a 10 00 01 8d d5 13 1a 00 6f 00 00 00 34 27 c8 00 00 73 ff',
      model: VehicleModel.raider,
    );
    expect(t.fuelGauge(model: VehicleModel.raider), 3);
  });

  test('percent displays report a percentage and no bars', () {
    const t = VehicleTelemetry(fuelLevel: 75);
    for (final model in [
      VehicleModel.apacheRr310,
      VehicleModel.apacheRtr310,
      VehicleModel.ronin,
    ]) {
      expect(t.fuelGauge(model: model), isNull);
      expect(t.fuelPercent(model: model), 75);
    }
    expect(t.fuelPercent(model: VehicleModel.apacheU449), isNull);
    expect(
      const VehicleTelemetry(
        fuelLevel: 0xFF,
      ).fuelPercent(model: VehicleModel.ronin),
      isNull,
    );
  });

  test('call buttons from the switch byte', () {
    expect(CallButton.fromSwitch(switchStatus: 1), CallButton.accept);
    expect(CallButton.fromSwitch(switchStatus: 2), CallButton.reject);
    expect(CallButton.fromSwitch(switchStatus: 3), CallButton.rejectWithSms);
    expect(CallButton.fromSwitch(switchStatus: 4), CallButton.voiceAssistant);
    expect(CallButton.fromSwitch(switchStatus: 64 | 2), CallButton.reject);
    expect(CallButton.fromSwitch(switchStatus: 0), isNull);
    expect(CallButton.fromSwitch(switchStatus: 128), isNull);
    expect(CallButton.fromSwitch(switchStatus: null), isNull);
  });

  test('Raider speedometer layout', () {
    final t = merge(
      '5a 11 00 00 00 03 00 07 00 e3 00 00 00 00 00 00 00 00 00 ff',
      model: VehicleModel.raider,
      current: merge(
        '5a 10 3e 00 07 f5 05 20 00 50 00 81 00 2d 01 2c 0b b8 00 ff',
        model: VehicleModel.raider,
      ),
    );
    expect(t.speedKmh, 62);
    expect(t.odometerKm, closeTo(203.7, 0.01));
    expect(t.tripKm, closeTo(30, 0.01));
    expect(t.rpm, 3000);
    expect(t.averageEconomyKmpl, 45);
    expect(
      CallButton.fromSwitch(switchStatus: t.switchStatus),
      CallButton.accept,
    );
    expect(t.gear, 3);
    expect(t.vehicleModelCode, 0xE3);
  });

  test('Apache telemetry', () {
    var t = const VehicleTelemetry();
    for (final hex in [
      '5a 10 50 00 07 f5 0a 20 00 60 00 02 00 2d 00 64 1f 40 00 ff',
      '5a 11 00 00 00 04 00 07 00 00 00 00 00 00 00 00 00 02 00 ff',
      '5a 12 1e 00 c8 00 00 00 00 00 00 00 00 00 00 00 00 00 00 ff',
      '5a 16 00 00 00 03 01 05 32 00 00 00 00 00 00 00 00 00 00 ff',
    ]) {
      t = merge(hex, current: t, model: VehicleModel.apacheU449);
    }
    expect(t.speedKmh, 80);
    expect(t.tripKm, closeTo(10, 0.01));
    expect(t.rpm, 8000);
    expect(
      CallButton.fromSwitch(switchStatus: t.switchStatus),
      CallButton.reject,
    );
    expect(t.gear, 4);
    expect(t.rideMode, 2);
    expect(t.leanAngle, 30);
    expect(t.rangeKm, 200);
    expect(t.lapNumber, 3);
    expect(t.raceBestLapCs, 6550);
    expect(t.raceTopSpeedKmh, isNull);
  });

  test('Ronin gear, mode, trips, range and fuel percent', () {
    var t = const VehicleTelemetry();
    for (final hex in [
      '5a 11 00 00 00 13 00 00 00 00 00 00 00 00 00 00 00 22 00 ff',
      '5a 19 00 00 00 04 d2 00 00 7b 00 00 c8 00 00 00 00 00 00 ff',
      '5a 10 28 00 00 64 4b 00 00 00 00 00 00 00 00 00 00 00 00 ff',
    ]) {
      t = merge(hex, current: t, model: VehicleModel.ronin);
    }
    expect(t.gear, 3);
    expect(t.rideMode, 2);
    expect(t.tripA, 123);
    expect(t.tripB, 12);
    expect(t.rangeKm, 200);
    expect(t.speedKmh, 40);
    expect(t.fuelStep, isNull);
    expect(t.fuelPercent(model: VehicleModel.ronin), 75);
  });

  test('iQube battery, range and trips', () {
    final t = merge(
      '5a 19 00 00 64 00 00 00 01 2c 00 00 00 00 00 00 00 00 00 ff',
      model: VehicleModel.iqubeU347,
      current: merge(
        '5a 13 4b 00 5a 00 00 00 00 00 00 00 00 00 00 00 00 00 00 ff',
        model: VehicleModel.iqubeU347,
      ),
    );
    expect(t.evBatteryPercent, 75);
    expect(t.rangeKm, 90);
    expect(t.tripA, 100);
    expect(t.tripB, 300);
    expect(t.averageEconomyKmpl, isNull);
  });

  test('merge keeps known fields when the next snapshot lacks them', () {
    const a = VehicleTelemetry(speedKmh: 10, rpm: 3000);
    const b = VehicleTelemetry(speedKmh: 20, gear: 2);
    expect(
      a.merge(next: b),
      const VehicleTelemetry(speedKmh: 20, rpm: 3000, gear: 2),
    );
  });
}
