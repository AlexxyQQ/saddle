import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/tyre_reading.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/lap_trigger.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_warning.dart';
import 'package:saddle/features/vehicle_status/domain/entities/lap_record.dart';
import 'package:saddle/features/vehicle_status/domain/entities/track_records.dart';
import 'package:saddle/features/vehicle_status/domain/entities/vehicle_status.dart';
import 'package:saddle/features/vehicle_status/domain/enums/status_view.dart';
import 'package:saddle/features/vehicle_status/domain/helpers/status_session.dart';

void main() {
  group('StatusSession', () {
    test(
      'tracks max lean angle only for lean-capable models and clears on reset',
      () {
        final session = StatusSession(records: const TrackRecords())
          ..observe(
            telemetry: const VehicleTelemetry(leanAngle: 28),
            model: VehicleModel.jupiterU279,
          );
        expect(session.maxLeanAngle, isNull);

        session
          ..observe(
            telemetry: const VehicleTelemetry(leanAngle: 22),
            model: VehicleModel.apacheRr310,
          )
          ..observe(
            telemetry: const VehicleTelemetry(leanAngle: 39),
            model: VehicleModel.apacheRr310,
          )
          ..observe(
            telemetry: const VehicleTelemetry(leanAngle: 15),
            model: VehicleModel.apacheRr310,
          );
        expect(session.maxLeanAngle, 39);

        session.reset();
        expect(session.maxLeanAngle, isNull);
      },
    );

    test('improves personal bests and preserves them across session reset', () {
      final session = StatusSession(
        records: const TrackRecords(
          bestLapCs: 6500,
          bestZeroToSixtyTenths: 38,
          topSpeedKmh: 132,
        ),
      );
      expect(session.takeRecordsChange(), isFalse);

      session.observe(
        telemetry: const VehicleTelemetry(
          lapNumber: 1,
          lapTimeCs: 6200,
          lapTrigger: LapTrigger.stop,
          zeroToSixtyTenths: 34,
          raceTopSpeedKmh: 145,
        ),
        model: VehicleModel.apacheRr310,
      );

      expect(session.takeRecordsChange(), isTrue);
      expect(session.takeRecordsChange(), isFalse);
      expect(session.laps, [const LapRecord(number: 1, timeCs: 6200)]);
      expect(
        session.records,
        const TrackRecords(
          bestLapCs: 6200,
          bestZeroToSixtyTenths: 34,
          topSpeedKmh: 145,
        ),
      );

      session.observe(
        telemetry: const VehicleTelemetry(
          raceBestLapCs: 7000,
          zeroToSixtyTenths: 40,
          raceTopSpeedKmh: 120,
        ),
        model: VehicleModel.apacheRr310,
      );
      expect(session.takeRecordsChange(), isFalse);

      session.reset();
      expect(session.laps, isEmpty);
      expect(
        session.records,
        const TrackRecords(
          bestLapCs: 6200,
          bestZeroToSixtyTenths: 34,
          topSpeedKmh: 145,
        ),
      );
    });

    test('ignores telemetry for EV models', () {
      final session = StatusSession(records: const TrackRecords())
        ..observe(
          telemetry: const VehicleTelemetry(leanAngle: 40, raceTopSpeedKmh: 90),
          model: VehicleModel.iqubeU347,
        );

      expect(session.maxLeanAngle, isNull);
      expect(session.records.isEmpty, isTrue);
      expect(session.takeRecordsChange(), isFalse);
    });
  });

  group('VehicleStatus section visibility and view state', () {
    const fullTelemetry = VehicleTelemetry(
      speedKmh: 68,
      rpm: 6400,
      gear: 4,
      rideMode: 2,
      throttleRaw: 60,
      leanAngle: 24,
      instantMileage: 32,
      averageEconomyKmpl: 35,
      warnings: {VehicleWarning.lowFuel},
      serviceReminder: 1,
      milCode: 0,
      engineTemp: 88,
      intakeTemp: 31,
      batteryVoltage: 126,
      engineLoad: 42,
      engineRunTime: 615,
      frontTyre: TyreReading(
        pressureTenths: 290,
        temperatureRaw: 72,
        batteryRaw: 30,
      ),
      rearTyre: TyreReading(
        pressureTenths: 320,
        temperatureRaw: 75,
        batteryRaw: 29,
      ),
      tripTenths: 125,
      tripA: 42,
      tripB: 18,
      averageSpeedKmh: 38,
      topSpeedKmh: 95,
      tripDistanceTenths: 140,
      tripTimeMinutes: 25,
      tripFuelTenths: 14,
      tripMileage: 33,
      zeroToSixtyTenths: 35,
      raceBestLapCs: 6120,
      raceTopSpeedKmh: 142,
      raceAverageKmh: 76,
    );

    test('exposes all sections for Apache RR310', () {
      const status = VehicleStatus(
        model: VehicleModel.apacheRr310,
        link: VehicleLinkStatus.connected,
        telemetry: fullTelemetry,
        laps: [LapRecord(number: 1, timeCs: 6120)],
        maxLeanAngle: 31,
      );

      expect(status.view, StatusView.live);
      expect(status.live?.gear, 4);
      expect(status.live?.rideMode, 2);
      expect(status.live?.throttlePercent, 60);
      expect(status.live?.leanAngle, 24);
      expect(status.live?.maxLeanAngle, 31);
      expect(status.health?.warnings, {VehicleWarning.lowFuel});
      expect(status.health?.intakeTempC, 31);
      expect(status.health?.batteryVolts, 12.6);
      expect(status.health?.shownMilCode, isNull);
      expect(status.tyres?.front?.pressure, 29.0);
      expect(status.tyres?.rear?.temperatureC, 35);
      expect(status.trips?.tripKm, 12.5);
      expect(status.track?.hasLapList, isTrue);
      expect(status.track?.zeroToSixtySeconds, 3.5);
    });

    test('shows milCode when non-zero or when engine lamp is active', () {
      const zeroWithLamp = VehicleStatus(
        model: VehicleModel.apacheRr310,
        link: VehicleLinkStatus.connected,
        telemetry: VehicleTelemetry(
          milCode: 0,
          warnings: {VehicleWarning.engineLamp},
        ),
      );
      const nonZeroWithoutLamp = VehicleStatus(
        model: VehicleModel.apacheRr310,
        link: VehicleLinkStatus.connected,
        telemetry: VehicleTelemetry(milCode: 12),
      );

      expect(zeroWithLamp.health?.shownMilCode, 0);
      expect(nonZeroWithoutLamp.health?.shownMilCode, 12);
    });

    test('filters unsupported fields for SmartXonnect and Jupiter', () {
      const smart = VehicleStatus(
        model: VehicleModel.ntorqSmartXonnect,
        link: VehicleLinkStatus.connected,
        telemetry: fullTelemetry,
      );
      expect(smart.live?.gear, isNull);
      expect(smart.live?.rideMode, isNull);
      expect(smart.live?.leanAngle, isNull);
      expect(smart.live?.throttlePercent, 30);
      expect(smart.health?.warnings, isNull);
      expect(smart.health?.intakeTempC, isNull);
      expect(smart.tyres, isNull);
      expect(smart.track?.hasLapList, isFalse);
      expect(smart.track?.raceTopSpeedKmh, 142);

      const jupiter = VehicleStatus(
        model: VehicleModel.jupiterU279,
        link: VehicleLinkStatus.connected,
        telemetry: fullTelemetry,
      );
      expect(jupiter.live?.gear, isNull);
      expect(jupiter.health?.warnings, isNull);
      expect(jupiter.tyres, isNull);
      expect(jupiter.track, isNull);
      expect(jupiter.trips, isNotNull);
    });

    test('hides sections when telemetry fields are null', () {
      const connectedEmpty = VehicleStatus(
        model: VehicleModel.apacheRr310,
        link: VehicleLinkStatus.connected,
        telemetry: VehicleTelemetry(),
      );
      expect(connectedEmpty.live, isNull);
      expect(connectedEmpty.health, isNull);
      expect(connectedEmpty.tyres, isNull);
      expect(connectedEmpty.trips, isNull);
      expect(connectedEmpty.track, isNull);
      expect(connectedEmpty.view, StatusView.waiting);

      const disconnectedEmpty = VehicleStatus(
        model: VehicleModel.apacheRr310,
        link: VehicleLinkStatus.disconnected,
        telemetry: VehicleTelemetry(),
      );
      expect(disconnectedEmpty.view, StatusView.unavailable);
    });

    test('reports lastKnown when disconnected with previous data', () {
      const disconnectedWithData = VehicleStatus(
        model: VehicleModel.raider,
        link: VehicleLinkStatus.disconnected,
        telemetry: VehicleTelemetry(speedKmh: 45, gear: 3),
      );
      expect(disconnectedWithData.view, StatusView.lastKnown);
      expect(disconnectedWithData.view.showsSections, isTrue);
      expect(disconnectedWithData.live?.gear, 3);
      expect(disconnectedWithData.track, isNull);
    });

    test('reports unsupported for EV models', () {
      const ev = VehicleStatus(
        model: VehicleModel.iqubeU347,
        link: VehicleLinkStatus.connected,
        telemetry: fullTelemetry,
      );
      expect(ev.view, StatusView.unsupported);
      expect(ev.live, isNull);
      expect(ev.health, isNull);
      expect(ev.tyres, isNull);
      expect(ev.trips, isNull);
      expect(ev.track, isNull);
    });
  });
}
