import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/range_estimate.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/range_source.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/range_estimator.dart';

void main() {
  const scooter = VehicleModel.ntorqU812;
  const profile = VehicleProfile(tankLitres: 5, ratedKmpl: 40);

  RangeEstimate? estimate({
    VehicleTelemetry telemetry = const VehicleTelemetry(),
    VehicleModel model = scooter,
    VehicleProfile profile = const VehicleProfile(),
  }) => RangeEstimator.estimate(
    telemetry: telemetry,
    model: model,
    profile: profile,
  );

  group('cluster range', () {
    test('loses to the calculation on fuel scooters', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(rangeKm: 87, fuelStep: 3),
          profile: profile,
        ),
        const RangeEstimate(km: 100, source: RangeSource.profile),
      );
    });

    test('is the fallback when there is no gauge', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(rangeKm: 87),
          profile: profile,
        ),
        const RangeEstimate(km: 87, source: RangeSource.cluster),
      );
    });

    test('zero and implausible values are ignored', () {
      for (final km in [0, 65535]) {
        expect(
          estimate(
            telemetry: VehicleTelemetry(rangeKm: km),
            profile: profile,
          ),
          isNull,
        );
      }
    });

    test('still wins for electric scooters', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(rangeKm: 61, evBatteryPercent: 50),
          model: VehicleModel.iqubeU829,
        ),
        const RangeEstimate(km: 61, source: RangeSource.cluster),
      );
    });
  });

  group('fuel anchor', () {
    final anchored = profile.copyWith(
      fuelAnchorOdometerTenths: 1000,
      fuelAnchorLitres: 3,
    );

    int? km({int? bars = 3, int? odo, VehicleProfile? bike}) => estimate(
      telemetry: VehicleTelemetry(fuelStep: bars, odometerTenths: odo),
      profile: bike ?? anchored,
    )?.km;

    test('falls by the distance ridden since the anchor', () {
      expect(km(odo: 1000), 120);
      expect(km(odo: 1300), 90);
    });

    test('is held inside the gauge band', () {
      expect(km(bars: 5, odo: 1000), 130);
      expect(km(bars: 1, odo: 1000), 70);
      expect(km(bars: 0, odo: 1000), 0);
    });

    test('is used unclamped without a gauge and never goes negative', () {
      expect(km(bars: null, odo: 1300), 90);
      expect(km(bars: null, odo: 9000), 0);
    });

    test('gives way to the gauge after an odometer rollback', () {
      expect(km(odo: 979), 100);
      expect(km(odo: 980), 120);
    });

    test('needs an odometer', () {
      expect(km(), 100);
      expect(km(bars: null), isNull);
    });

    test('is absent when only one half is stored', () {
      expect(const VehicleProfile(fuelAnchorLitres: 3).fuelAnchor, isNull);
      expect(
        const VehicleProfile(fuelAnchorOdometerTenths: 3).fuelAnchor,
        isNull,
      );
    });
  });

  group('gauge band', () {
    test('widens the bar by three quarters of a bar on each side', () {
      final band = RangeEstimator.gaugeBand(
        reading: 3,
        model: scooter,
        tank: 5,
      );
      expect(band.low, closeTo(1.25, 1e-9));
      expect(band.high, closeTo(3.75, 1e-9));
    });

    test('stays inside the tank', () {
      expect(
        RangeEstimator.gaugeBand(reading: 1, model: scooter, tank: 5).low,
        0,
      );
      expect(
        RangeEstimator.gaugeBand(reading: 5, model: scooter, tank: 5).high,
        5,
      );
    });

    test('is five points either side of a percentage', () {
      final band = RangeEstimator.gaugeBand(
        reading: 50,
        model: VehicleModel.ronin,
        tank: 10,
      );
      expect(band.low, closeTo(4.5, 1e-9));
      expect(band.high, closeTo(5.5, 1e-9));
    });
  });

  group('fuel scooters', () {
    test('a fuel percentage times the tank times the rated mileage', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelLevel: 50),
          model: VehicleModel.apacheRtr310,
          profile: const VehicleProfile(tankLitres: 10, ratedKmpl: 30),
        ),
        const RangeEstimate(km: 150, source: RangeSource.profile),
      );
    });

    test('gauge bars use the middle of the lit bar', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          profile: profile,
        ),
        const RangeEstimate(km: 100, source: RangeSource.profile),
      );
    });

    test('a full gauge reads just under a full tank', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 5),
          profile: profile,
        )?.km,
        180,
      );
    });

    test('the bar count follows the model gauge', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 4),
          model: VehicleModel.apacheU449,
          profile: profile,
        )?.km,
        88,
      );
    });

    test('an empty gauge is zero, never negative', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 0),
          profile: profile,
        ),
        const RangeEstimate(km: 0, source: RangeSource.profile),
      );
    });

    test('the learned mileage beats the cluster economy and the rating', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(
            fuelStep: 3,
            averageEconomyKmpl: 60,
          ),
          profile: profile.copyWith(learnedKmpl: 50),
        ),
        const RangeEstimate(km: 125, source: RangeSource.fuelLog),
      );
    });

    test('the cluster economy beats the rating', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(
            fuelStep: 3,
            averageEconomyKmpl: 60,
          ),
          profile: profile,
        ),
        const RangeEstimate(km: 150, source: RangeSource.clusterEconomy),
      );
    });

    test('a zero cluster economy falls through to the rating', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 3, averageEconomyKmpl: 0),
          profile: profile,
        )?.source,
        RangeSource.profile,
      );
    });

    test('model defaults fill a blank profile', () {
      final specs = scooter.specs;
      final expected =
          (2.5 / scooter.fuelGaugeBars * specs.tankLitres! * specs.typicalKmpl!)
              .round();
      expect(
        estimate(telemetry: const VehicleTelemetry(fuelStep: 3)),
        RangeEstimate(km: expected, source: RangeSource.profile),
      );
    });

    test('the profile tank overrides the model tank', () {
      final stock = estimate(telemetry: const VehicleTelemetry(fuelStep: 3));
      final bigger = estimate(
        telemetry: const VehicleTelemetry(fuelStep: 3),
        profile: const VehicleProfile(tankLitres: 20),
      );
      expect(bigger!.km, greaterThan(stock!.km));
    });

    test('is null without a fuel reading', () {
      expect(estimate(profile: profile), isNull);
    });

    test('is null for a percentage model that has no percentage yet', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          model: VehicleModel.ronin,
          profile: profile,
        ),
        isNull,
      );
    });

    test('a zero tank or rating falls back to the model defaults', () {
      final stock = estimate(telemetry: const VehicleTelemetry(fuelStep: 3));
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          profile: const VehicleProfile(tankLitres: 0, ratedKmpl: 0),
        ),
        stock,
      );
    });

    test('a bogus learned mileage is skipped', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          profile: profile.copyWith(learnedKmpl: 900),
        )?.source,
        RangeSource.profile,
      );
    });
  });

  group('electric scooters', () {
    const ev = VehicleModel.iqubeU829;

    test('battery percent times the profile full range', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(evBatteryPercent: 40),
          model: ev,
          profile: const VehicleProfile(fullRangeKm: 100),
        ),
        const RangeEstimate(km: 40, source: RangeSource.profile),
      );
    });

    test('falls back to the model full range', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(evBatteryPercent: 100),
          model: ev,
        )?.km,
        ev.specs.fullRangeKm,
      );
    });

    test('is null without a battery reading', () {
      expect(estimate(model: ev), isNull);
    });

    test('rejects a battery percent out of range', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(evBatteryPercent: 200),
          model: ev,
        ),
        isNull,
      );
    });

    test('an empty battery is zero kilometres', () {
      expect(
        estimate(
          telemetry: const VehicleTelemetry(evBatteryPercent: 0),
          model: ev,
        )?.km,
        0,
      );
    });
  });

  test('fuelFraction is exposed for the gauge', () {
    expect(
      RangeEstimator.fuelFraction(
        telemetry: const VehicleTelemetry(fuelLevel: 80),
        model: VehicleModel.ronin,
      ),
      0.8,
    );
    expect(
      RangeEstimator.fuelFraction(
        telemetry: const VehicleTelemetry(),
        model: scooter,
      ),
      isNull,
    );
  });
}
