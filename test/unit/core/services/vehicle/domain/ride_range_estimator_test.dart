import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/fuel_anchor.dart';
import 'package:saddle/core/services/vehicle/domain/entities/range_estimate.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/range_source.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/ride_range_estimator.dart';

void main() {
  const scooter = VehicleModel.ntorqU812;
  const rated = VehicleProfile(tankLitres: 5, ratedKmpl: 40);
  final start = DateTime.utc(2026);
  late RideRangeEstimator ride;
  late VehicleProfile stored;
  late List<FuelAnchor> writes;
  late int second;

  setUp(() {
    ride = RideRangeEstimator();
    stored = rated;
    writes = [];
    second = 0;
  });

  VehicleProfile anchored({required int odo, required double litres}) =>
      stored.copyWith(fuelAnchorOdometerTenths: odo, fuelAnchorLitres: litres);

  RideRange feed({
    int? bars,
    int? odo,
    int? percent,
    int? cluster,
    int? average,
    int? speed,
    int after = 0,
    String bike = 'A',
    VehicleModel model = scooter,
    bool persist = true,
  }) {
    second += after;
    final result = ride.update(
      bike: bike,
      telemetry: VehicleTelemetry(
        fuelStep: bars,
        fuelLevel: percent,
        odometerTenths: odo,
        rangeKm: cluster,
        averageEconomyKmpl: average,
        speedKmh: speed,
      ),
      model: model,
      profile: stored,
      now: start.add(Duration(seconds: second)),
    );
    final anchor = result.anchor;
    if (anchor != null) {
      writes.add(anchor);
      if (persist) {
        stored = anchored(odo: anchor.odometerTenths, litres: anchor.litres);
      }
    }
    return result;
  }

  int? km({
    int? bars,
    int? odo,
    int? percent,
    int? cluster,
    int? average,
    int after = 0,
    VehicleModel model = scooter,
  }) => feed(
    bars: bars,
    odo: odo,
    percent: percent,
    cluster: cluster,
    average: average,
    after: after,
    model: model,
  ).estimate?.km;

  int? settle({
    int? bars,
    int? odo,
    int? percent,
    VehicleModel model = scooter,
  }) {
    feed(bars: bars, odo: odo, percent: percent, model: model);
    return km(bars: bars, odo: odo, percent: percent, after: 10, model: model);
  }

  test('seeds from the middle of the bar and writes the anchor once', () {
    expect(km(bars: 5, odo: 1000), 180);
    expect(km(bars: 5, odo: 1000, after: 1), 180);
    expect(km(bars: 5, odo: 1010, after: 1), 179);
    expect(writes, const [FuelAnchor(odometerTenths: 1000, litres: 4.5)]);
  });

  test('a 60 km ride falls by exactly the odometer distance', () {
    const speeds = [0, 18, 42, 67, 90, 35];
    var previous = 180;
    for (var tenths = 0; tenths <= 600; tenths += 3) {
      final bars = tenths < 220 ? 5 : (tenths < 550 ? 4 : 3);
      final range = feed(
        bars: bars,
        odo: 5000 + tenths,
        speed: speeds[tenths ~/ 3 % speeds.length],
        average: tenths == 0 ? 40 : 30 + tenths ~/ 3 % 25,
        after: 4,
      ).estimate!.km;
      expect(range, closeTo(180 - tenths / 10, 1), reason: 'at $tenths');
      expect(range, lessThanOrEqualTo(previous), reason: 'at $tenths');
      previous = range;
    }
    expect(previous, 120);
  });

  test('the economy stays frozen while the cluster average moves', () {
    expect(km(bars: 5, odo: 0, average: 40), 180);
    expect(km(bars: 5, odo: 0, average: 60, after: 1), 180);
    expect(km(bars: 5, odo: 100, average: 20, after: 1), 170);
  });

  test('a better source or a new profile value re-reads the economy', () {
    expect(km(bars: 5, odo: 0), 180);
    expect(km(bars: 5, odo: 0, average: 44, after: 1), 198);
    expect(km(bars: 5, odo: 0, after: 1), 198);
    stored = stored.copyWith(learnedKmpl: 50);
    expect(km(bars: 5, odo: 0, average: 44, after: 1), 225);
    stored = stored.copyWith(learnedKmpl: null);
    expect(km(bars: 5, odo: 0, after: 1), 180);
  });

  test('a gauge flicker is ignored', () {
    expect(km(bars: 5, odo: 0), 180);
    expect(km(bars: 2, odo: 0, after: 1), 180);
    expect(km(bars: 2, odo: 0, after: 8), 180);
    expect(km(bars: 5, odo: 0, after: 1), 180);
    expect(km(bars: 2, odo: 0, after: 1), 180);
    expect(km(bars: 2, odo: 0, after: 9), 180);
    expect(writes, hasLength(1));
  });

  test('a settled bar drop re-anchors without a jump', () {
    km(bars: 5, odo: 0);
    expect(km(bars: 4, odo: 200, after: 600), 160);
    expect(km(bars: 4, odo: 200, after: 10), 160);
    expect(writes.last, const FuelAnchor(odometerTenths: 200, litres: 4));
    expect(km(bars: 4, odo: 300, after: 60), 150);
  });

  test('a wildly high anchor is pulled into the gauge band and falls', () {
    stored = anchored(odo: 0, litres: 5);
    expect(km(bars: 2, odo: 0), 110);
    expect(writes, isEmpty);
    expect(km(bars: 2, odo: 0, after: 10), 110);
    expect(writes, const [FuelAnchor(odometerTenths: 0, litres: 2.75)]);
    expect(km(bars: 2, odo: 100, after: 60), 100);
  });

  test('a wildly low anchor is held up by the band until a bar drops', () {
    stored = anchored(odo: 0, litres: 0.1);
    expect(km(bars: 5, odo: 0), 130);
    expect(km(bars: 5, odo: 0, after: 10), 130);
    expect(writes, isEmpty);
    expect(settle(bars: 4, odo: 100), 130);
    expect(km(bars: 4, odo: 200, after: 60), 120);
  });

  test(
    'a settled empty gauge is zero and a brief slosh does not add range',
    () {
      expect(km(bars: 1, odo: 0), 20);
      expect(km(bars: 0, odo: 0, after: 1), 20);
      expect(km(bars: 0, odo: 0, after: 10), 0);
      expect(writes.last, const FuelAnchor(odometerTenths: 0, litres: 0));
      expect(km(bars: 1, odo: 0, after: 1), 0);
      expect(km(bars: 0, odo: 0, after: 5), 0);
      expect(km(bars: 1, odo: 0, after: 1), 0);
      expect(km(bars: 1, odo: 0, after: 5), 0);
    },
  );

  test('an empty first reading waits before it is believed', () {
    stored = anchored(odo: 0, litres: 4);
    expect(km(bars: 0, odo: 0), 0);
    expect(writes, isEmpty);
    expect(km(bars: 5, odo: 0, after: 1), 160);
    expect(writes, isEmpty);
  });

  test('a one bar rise does not re-anchor above the old band', () {
    stored = anchored(odo: 0, litres: 2);
    expect(km(bars: 3, odo: 0), 80);
    expect(settle(bars: 4, odo: 0), 90);
    expect(writes, isEmpty);
    expect(stored.fuelAnchor, const FuelAnchor(odometerTenths: 0, litres: 2));
  });

  test('a refuel seen on the gauge alone takes the middle of the new bar', () {
    expect(km(bars: 1, odo: 0), 20);
    expect(settle(bars: 4, odo: 0), 140);
    expect(writes.last, const FuelAnchor(odometerTenths: 0, litres: 3.5));
  });

  test('a two bar rise is not mistaken for the fuel already counted', () {
    stored = anchored(odo: 0, litres: 2.7);
    expect(km(bars: 2, odo: 0), 108);
    expect(settle(bars: 4, odo: 0), 140);
  });

  test('a fill logged before the gauge moves survives the refuel', () {
    km(bars: 1, odo: 0);
    stored = anchored(odo: 10, litres: 5);
    expect(km(bars: 1, odo: 10, after: 1), 70);
    expect(settle(bars: 5, odo: 10), 200);
    expect(stored.fuelAnchor, const FuelAnchor(odometerTenths: 10, litres: 5));
  });

  test(
    'a fill logged after the gauge moved replaces the middle of the bar',
    () {
      km(bars: 1, odo: 0);
      expect(settle(bars: 5, odo: 10), 180);
      stored = anchored(odo: 10, litres: 5);
      expect(km(bars: 5, odo: 10, after: 1), 200);
    },
  );

  test('a full tank claimed after a partial refuel keeps the gauge value', () {
    km(bars: 1, odo: 0);
    expect(settle(bars: 3, odo: 10), 100);
    stored = anchored(odo: 10, litres: 5);
    expect(km(bars: 3, odo: 10, after: 1), 100);
    expect(
      stored.fuelAnchor,
      const FuelAnchor(odometerTenths: 10, litres: 2.5),
    );
    expect(km(bars: 3, odo: 110, after: 60), 90);
  });

  test('a full tank claimed before a partial refuel keeps the gauge value', () {
    km(bars: 1, odo: 0);
    stored = anchored(odo: 10, litres: 5);
    km(bars: 1, odo: 10, after: 1);
    expect(settle(bars: 3, odo: 10), 100);
  });

  test('an anchor above a steady gauge starts falling once it holds', () {
    km(bars: 3, odo: 0);
    stored = anchored(odo: 0, litres: 5);
    expect(km(bars: 3, odo: 0, after: 1), 150);
    expect(km(bars: 3, odo: 0, after: 10), 150);
    expect(km(bars: 3, odo: 100, after: 60), 140);
  });

  test('a lost link keeps the range', () {
    km(bars: 5, odo: 0);
    ride.suspend();
    expect(km(bars: 5, odo: 0, after: 300), 180);
    expect(writes, hasLength(1));
  });

  test('distance ridden without the phone is subtracted at once', () {
    km(bars: 5, odo: 0);
    ride.suspend();
    expect(km(bars: 3, odo: 1000, after: 9000), 80);
    expect(writes.last, const FuelAnchor(odometerTenths: 1000, litres: 2));
  });

  test('a refuel while disconnected is found once the gauge holds', () {
    km(bars: 1, odo: 0);
    ride.suspend();
    feed(bars: 4, odo: 20, after: 600);
    expect(km(bars: 4, odo: 20, after: 10), 140);
  });

  test('a restarted app restores the range from the stored anchor', () {
    km(bars: 5, odo: 0);
    km(bars: 5, odo: 100, after: 60);
    ride = RideRangeEstimator();
    writes.clear();
    expect(km(bars: 5, odo: 100, after: 60), 170);
    expect(km(bars: 5, odo: 250, after: 60), 155);
    expect(writes, isEmpty);
  });

  test('an odometer rollback seeds again, a small one is tolerated', () {
    km(bars: 5, odo: 1000);
    expect(km(bars: 5, odo: 980, after: 1), 180);
    expect(writes, hasLength(1));
    expect(km(bars: 5, odo: 500, after: 1), 180);
    expect(km(bars: 5, odo: 500, after: 10), 180);
    expect(writes.last, const FuelAnchor(odometerTenths: 500, litres: 4.5));
  });

  test('a single bad odometer frame keeps the anchor and the range', () {
    km(bars: 5, odo: 1000);
    expect(km(bars: 5, odo: 1200, after: 60), 160);
    expect(km(bars: 5, odo: 0, after: 1), 160);
    expect(km(bars: 5, odo: 1210, after: 20), 159);
    expect(writes, hasLength(1));
  });

  test('a small top up of an empty tank restores the range', () {
    km(bars: 1, odo: 0);
    expect(settle(bars: 0, odo: 10), 0);
    expect(settle(bars: 1, odo: 10), 20);
    expect(writes.last, const FuelAnchor(odometerTenths: 10, litres: 0.5));
  });

  test('a small top up is noticed after the app restarts', () {
    stored = anchored(odo: 10, litres: 0);
    km(bars: 1, odo: 10);
    expect(km(bars: 1, odo: 10, after: 10), 20);
  });

  test('a replaced cluster found on reconnect seeds from its gauge', () {
    km(bars: 5, odo: 1000);
    ride.suspend();
    km(bars: 4, odo: 5, after: 600);
    expect(km(bars: 4, odo: 5, after: 10), 140);
    expect(writes.last, const FuelAnchor(odometerTenths: 5, litres: 3.5));
  });

  test('an older stored anchor does not undo a write in flight', () {
    feed(bars: 5, odo: 0, persist: false);
    feed(bars: 2, odo: 0, after: 1, persist: false);
    feed(bars: 2, odo: 0, after: 10, persist: false);
    final first = writes.first;
    stored = anchored(odo: first.odometerTenths, litres: first.litres);
    expect(km(bars: 2, odo: 100, after: 1), 100);
    expect(writes, const [
      FuelAnchor(odometerTenths: 0, litres: 4.5),
      FuelAnchor(odometerTenths: 0, litres: 2.75),
    ]);
  });

  test('a cleared anchor seeds again from the gauge', () {
    stored = anchored(odo: 0, litres: 5);
    expect(km(bars: 5, odo: 0), 200);
    stored = stored.copyWith(
      fuelAnchorOdometerTenths: null,
      fuelAnchorLitres: null,
    );
    expect(km(bars: 5, odo: 0, after: 1), 180);
  });

  test('an anchor change is adopted without waiting for telemetry', () {
    km(bars: 5, odo: 0);
    ride
      ..adopt(bike: 'A', profile: anchored(odo: 0, litres: 4))
      ..adopt(bike: 'B', profile: anchored(odo: 0, litres: 1));
    stored = anchored(odo: 0, litres: 4);
    expect(km(bars: 5, odo: 0, after: 1), 160);
  });

  test('another bike starts again from its own anchor', () {
    km(bars: 5, odo: 0);
    stored = anchored(odo: 0, litres: 1.5);
    expect(feed(bars: 2, odo: 0, bike: 'B').estimate?.km, 60);
  });

  test('the calculation wins over the cluster range', () {
    expect(
      feed(bars: 5, odo: 0, cluster: 90).estimate,
      const RangeEstimate(km: 180, source: RangeSource.profile),
    );
  });

  test('without a gauge the anchor is used unclamped', () {
    stored = anchored(odo: 0, litres: 3);
    expect(km(odo: 100), 110);
  });

  test('without an odometer the gauge alone is used', () {
    expect(km(bars: 3), 100);
    expect(writes, isEmpty);
  });

  test('the cluster range is used when nothing else is known', () {
    expect(km(), isNull);
    expect(
      feed(cluster: 71).estimate,
      const RangeEstimate(km: 71, source: RangeSource.cluster),
    );
  });

  test('gives no estimate before the first reading of a known anchor', () {
    stored = anchored(odo: 0, litres: 3);
    expect(feed(cluster: 71).estimate, isNull);
  });

  test('a percent model uses a five point band and a fifteen point refuel', () {
    const ronin = VehicleModel.ronin;
    expect(km(percent: 50, odo: 0, model: ronin), 100);
    expect(km(percent: 50, odo: 600, after: 60, model: ronin), 90);
    expect(settle(percent: 49, odo: 600, model: ronin), 90);
    expect(settle(percent: 80, odo: 600, model: ronin), 160);
    expect(settle(percent: 0, odo: 600, model: ronin), 0);
  });

  test('electric scooters keep the cluster range and battery estimate', () {
    const ev = VehicleModel.iqubeU829;
    stored = const VehicleProfile(fullRangeKm: 100);
    RangeEstimate? sample({int? cluster}) => ride
        .update(
          bike: 'A',
          telemetry: VehicleTelemetry(evBatteryPercent: 40, rangeKm: cluster),
          model: ev,
          profile: stored,
          now: start,
        )
        .estimate;

    expect(sample()?.km, 40);
    expect(sample(cluster: 61)?.km, 61);
    expect(writes, isEmpty);
  });
}
