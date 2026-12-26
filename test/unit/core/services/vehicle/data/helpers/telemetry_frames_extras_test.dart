import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/telemetry_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/lap_trigger.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_warning.dart';

void main() {
  List<int> raw(int did, Map<int, int> bytes) {
    final frame = List<int>.filled(20, 0);
    frame[0] = 0x5A;
    frame[1] = did;
    frame[19] = 0xFF;
    bytes.forEach((index, value) => frame[index] = value);
    return frame;
  }

  VehicleTelemetry merge(
    VehicleModel model,
    int did,
    Map<int, int> bytes, {
    VehicleTelemetry current = const VehicleTelemetry(),
  }) => TelemetryFrames.merge(
    current: current,
    frame: raw(did, bytes),
    model: model,
  );

  group('5A 18', () {
    test('intake and engine temperature are offset by 40', () {
      for (final model in [
        VehicleModel.ntorqU812,
        VehicleModel.raider,
        VehicleModel.apacheRr310,
        VehicleModel.ronin,
      ]) {
        final t = merge(model, 0x18, {7: 0x2E, 8: 0x5A});
        expect(t.intakeTemp, 6, reason: model.name);
        expect(t.engineTemp, 50, reason: model.name);
      }
    });

    test('the SmartXonnect LCD keeps its intake raw', () {
      for (final model in [
        VehicleModel.ntorqSmartXonnect,
        VehicleModel.jupiterU408,
        VehicleModel.jupiterU532,
      ]) {
        final t = merge(model, 0x18, {7: 0x2E, 8: 0x5A});
        expect(t.intakeTemp, 0x2E, reason: model.name);
        expect(t.engineTemp, 50, reason: model.name);
      }
    });
  });

  group('5A 11', () {
    test('Raider gear and Apache ride mode use the low nibble', () {
      expect(merge(VehicleModel.raider, 0x11, {5: 0x25}).gear, 5);
      expect(merge(VehicleModel.apacheU449, 0x11, {5: 0x25}).gear, 5);
      expect(merge(VehicleModel.apacheU796, 0x11, {5: 0x25}).gear, 0x25);
      expect(merge(VehicleModel.apacheRr310, 0x11, {17: 0x12}).rideMode, 2);
      expect(merge(VehicleModel.apacheRr310, 0x11, {17: 0x05}).rideMode, 0);
      expect(merge(VehicleModel.apacheU797, 0x11, {17: 0x13}).rideMode, 3);
    });

    test('lamps and states decode on Raider, Ronin and Apache', () {
      final t = merge(VehicleModel.raider, 0x11, {3: 0x40, 6: 1, 13: 0x99});
      expect(t.warnings, {
        VehicleWarning.sideStand,
        VehicleWarning.killSwitch,
        VehicleWarning.neutral,
        VehicleWarning.highBeam,
        VehicleWarning.engineLamp,
        VehicleWarning.lowFuel,
      });
      expect(t.hasWarning(warning: VehicleWarning.absLamp), isFalse);
      expect(merge(VehicleModel.ronin, 0x11, {13: 0x20}).warnings, {
        VehicleWarning.absLamp,
      });
      expect(merge(VehicleModel.apacheU796, 0x11, {}).warnings, isEmpty);
    });

    test('nothing is decoded on models without lamps', () {
      expect(merge(VehicleModel.ntorqU812, 0x11, {3: 0x40}).warnings, isNull);
      expect(merge(VehicleModel.iqubeU829, 0x11, {3: 0x40}).warnings, isNull);
    });

    test('the 310 reads battery and engine temperature, not lamps', () {
      final t = merge(VehicleModel.apacheRr310, 0x11, {
        3: 0x40,
        6: 126,
        13: 0x30,
      });
      expect(t.warnings, {VehicleWarning.sideStand});
      expect(t.clusterBatteryRaw, 126);
      expect(t.clusterEngineTempC, 0x30 - 25);
      expect(
        merge(VehicleModel.apacheRr310, 0x11, {13: 0x10}).clusterEngineTempC,
        0,
      );
      expect(
        merge(VehicleModel.raider, 0x11, {6: 9}).clusterBatteryRaw,
        isNull,
      );
    });
  });

  group('5A 10', () {
    test('Jupiter layout reads throttle and 0-60', () {
      final t = merge(VehicleModel.ntorqU812, 0x10, {10: 100, 13: 8});
      expect(t.throttleRaw, 100);
      expect(t.throttlePercent(model: VehicleModel.ntorqU812), 50);
      expect(t.zeroToSixtySeconds, 0.8);
    });

    test('a 0-60 above 150 is ignored', () {
      const before = VehicleTelemetry(zeroToSixtyTenths: 9);
      final t = merge(VehicleModel.ntorqU812, 0x10, {13: 200}, current: before);
      expect(t.zeroToSixtyTenths, 9);
    });

    test('the iQube has neither', () {
      final t = merge(VehicleModel.iqubeU829, 0x10, {10: 100, 13: 8});
      expect(t.throttleRaw, isNull);
      expect(t.zeroToSixtyTenths, isNull);
    });

    test('TFT layout reads throttle, 0-60 and instant mileage', () {
      final t = merge(VehicleModel.raider, 0x10, {8: 33, 10: 40, 12: 95});
      expect(t.throttleRaw, 40);
      expect(t.throttlePercent(model: VehicleModel.raider), 20);
      expect(t.zeroToSixtyTenths, 95);
      expect(t.instantMileage, 33);
    });

    test('the 310 throttle is not halved and other Apaches have none', () {
      final t = merge(VehicleModel.apacheRr310, 0x10, {10: 80});
      expect(t.throttlePercent(model: VehicleModel.apacheRr310), 80);
      expect(t.throttlePercent(model: VehicleModel.apacheU796), isNull);
    });
  });

  group('5A 12', () {
    final trip = {
      2: 12,
      3: 0x01,
      4: 0x23,
      5: 7,
      6: 3,
      7: 20,
      8: 0x01,
      9: 0x59,
      10: 1,
      11: 30,
      12: 45,
      13: 0,
      14: 25,
    };

    test('Apache, Ronin and Raider carry the trip extras', () {
      for (final model in [
        VehicleModel.apacheRr310,
        VehicleModel.ronin,
        VehicleModel.raider,
      ]) {
        final t = merge(model, 0x12, trip);
        expect(t.leanAngle, 12, reason: model.name);
        expect(t.rangeKm, 291, reason: model.name);
        expect(t.wheelieAngle, 7, reason: model.name);
        expect(t.accelerationLevel, 1, reason: model.name);
        expect(t.torque, 20, reason: model.name);
        expect(t.tripDistanceKm, 34.5, reason: model.name);
        expect(t.tripTime, const Duration(minutes: 90), reason: model.name);
        expect(t.tripMileage, 45, reason: model.name);
        expect(t.tripFuel, 2.5, reason: model.name);
      }
    });

    test('an acceleration code above 6 has no level', () {
      expect(
        merge(VehicleModel.apacheRr310, 0x12, {6: 7}).accelerationLevel,
        null,
      );
      expect(
        merge(VehicleModel.apacheRr310, 0x12, {6: 0}).accelerationLevel,
        -2,
      );
    });

    test('other families ignore it', () {
      expect(merge(VehicleModel.ntorqU812, 0x12, trip).wheelieAngle, isNull);
    });
  });

  group('5A 16', () {
    test('Apache lap time, best lap and trigger', () {
      final t = merge(VehicleModel.apacheU796, 0x16, {
        2: 1,
        3: 23,
        4: 45,
        5: 3,
        6: 0,
        7: 59,
        8: 10,
        9: 2,
        10: 1,
      });
      expect(t.lapTimeCs, 8345);
      expect(t.lapTime, const Duration(milliseconds: 83450));
      expect(t.lapNumber, 3);
      expect(t.raceBestLapCs, 5910);
      expect(t.bestLapNumber, 2);
      expect(t.lapTrigger, LapTrigger.start);
      expect(
        merge(VehicleModel.apacheU796, 0x16, {10: 2}).lapTrigger,
        LapTrigger.stop,
      );
      expect(merge(VehicleModel.apacheU796, 0x16, {10: 0}).lapTrigger, isNull);
    });

    test('Jupiter race stats keep their own layout', () {
      expect(merge(VehicleModel.ntorqU812, 0x16, {2: 1}).lapTimeCs, isNull);
    });
  });

  group('5A 19', () {
    test('Raider and U449 read Trip A and range, not economy', () {
      for (final model in [VehicleModel.raider, VehicleModel.apacheU449]) {
        final t = merge(model, 0x19, {
          5: 0x01,
          6: 0x2C,
          8: 0x00,
          9: 0x64,
          11: 0x00,
          12: 0xC8,
        });
        expect(t.tripA, 30, reason: model.name);
        expect(t.rangeKm, 200, reason: model.name);
        expect(t.tripB, isNull, reason: model.name);
        expect(t.averageEconomyKmpl, isNull, reason: model.name);
        expect(t.instantEconomy, isNull, reason: model.name);
      }
    });

    test('Jupiter economy is unchanged', () {
      final t = merge(VehicleModel.ntorqU812, 0x19, {8: 40, 9: 50, 12: 100});
      expect(t.averageEconomyKmpl, 40);
      expect(t.instantEconomy, 50);
    });

    test('other Apaches keep the economy layout', () {
      final t = merge(VehicleModel.apacheRr310, 0x19, {8: 40});
      expect(t.averageEconomyKmpl, 40);
    });
  });

  group('5A 5F', () {
    final front = {10: 36, 11: 75, 12: 0x01, 13: 0xF4};
    final rear = {10: 30, 11: 80, 12: 0x21, 13: 0x90};

    test('each wheel is kept apart', () {
      final first = merge(VehicleModel.apacheRr310, 0x5F, front);
      final both = merge(VehicleModel.apacheRtr310, 0x5F, rear, current: first);
      expect(both.frontTyre?.pressure, 50);
      expect(both.frontTyre?.temperatureC, 35);
      expect(both.frontTyre?.batteryVolts, 3.6);
      expect(both.rearTyre?.pressure, 40);
      expect(both.rearTyre?.temperatureC, 40);
      expect(both.rearTyre?.batteryVolts, 3);
    });

    test('models without sensors ignore it', () {
      expect(
        merge(VehicleModel.apacheU796, 0x5F, front),
        const VehicleTelemetry(),
      );
      expect(merge(VehicleModel.raider, 0x5F, front).frontTyre, isNull);
    });

    test('a short frame is ignored', () {
      final t = TelemetryFrames.merge(
        current: const VehicleTelemetry(),
        frame: const [0x5A, 0x5F, 0, 0, 0],
        model: VehicleModel.apacheRr310,
      );
      expect(t.frontTyre, isNull);
      expect(t.rearTyre, isNull);
    });
  });
}
