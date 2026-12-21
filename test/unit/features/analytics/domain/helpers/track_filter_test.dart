import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/domain/entities/geo_fix.dart';
import 'package:saddle/features/analytics/domain/enums/fix_verdict.dart';
import 'package:saddle/features/analytics/domain/helpers/geo_math.dart';
import 'package:saddle/features/analytics/domain/helpers/track_filter.dart';

abstract final class _Ride {
  static const double metresPerDegree = 111195;

  static GeoFix north({
    required int second,
    required double metres,
    double speedMps = 10,
    double accuracyM = 5,
    double eastMetres = 0,
  }) => GeoFix(
    t: second * 1000,
    latitude: 27.7 + metres / metresPerDegree,
    longitude: 85.3 + eastMetres / metresPerDegree,
    accuracyM: accuracyM,
    speedMps: speedMps,
  );
}

void main() {
  test('a straight ride at 10 m/s measures its haversine length', () {
    final filter = TrackFilter();
    for (var s = 0; s <= 60; s++) {
      expect(
        filter.add(
          fix: _Ride.north(second: s, metres: s * 10.0),
        ),
        FixVerdict.accepted,
      );
    }
    expect(filter.distanceM, closeTo(600, 6));
    expect(filter.track.points, hasLength(61));
  });

  test('fixes worse than the accuracy limit are discarded', () {
    final filter = TrackFilter();
    expect(
      filter.add(fix: _Ride.north(second: 0, metres: 0, accuracyM: 80)),
      FixVerdict.inaccurate,
    );
    expect(filter.track.points, isEmpty);
  });

  test('an impossible jump is dropped and the line stays on the road', () {
    final filter = TrackFilter()
      ..add(fix: _Ride.north(second: 0, metres: 0))
      ..add(fix: _Ride.north(second: 1, metres: 10));
    expect(
      filter.add(fix: _Ride.north(second: 2, metres: 2000)),
      FixVerdict.jump,
    );
    expect(
      filter.add(fix: _Ride.north(second: 3, metres: 30)),
      FixVerdict.accepted,
    );
    expect(filter.distanceM, closeTo(30, 3));
  });

  test('repeated consistent jumps re-anchor without adding distance', () {
    final filter = TrackFilter()..add(fix: _Ride.north(second: 0, metres: 0));
    for (var s = 1; s <= TrackFilter.resetAfterJumps; s++) {
      filter.add(
        fix: _Ride.north(second: s, metres: 50000 + s * 10.0),
      );
    }
    expect(filter.distanceM, 0);
    filter.add(
      fix: _Ride.north(
        second: TrackFilter.resetAfterJumps + 1,
        metres: 50000 + (TrackFilter.resetAfterJumps + 1) * 10.0,
      ),
    );
    expect(filter.distanceM, closeTo(10, 2));
  });

  test('out-of-order fixes are stale', () {
    final filter = TrackFilter()..add(fix: _Ride.north(second: 5, metres: 0));
    expect(
      filter.add(fix: _Ride.north(second: 4, metres: 0)),
      FixVerdict.stale,
    );
  });

  test('smoothing damps jitter without cutting a right-angle corner', () {
    final filter = TrackFilter();
    for (var s = 0; s <= 20; s++) {
      filter.add(
        fix: _Ride.north(
          second: s,
          metres: s * 10.0,
          eastMetres: s.isEven ? 3 : -3,
        ),
      );
    }
    for (var s = 21; s <= 40; s++) {
      filter.add(
        fix: _Ride.north(second: s, metres: 200, eastMetres: (s - 20) * 10.0),
      );
    }
    expect(filter.distanceM, closeTo(400, 25));
    final corner = filter.track.points.firstWhere((p) => p.t == 20000);
    final cornerError = GeoMath.haversineM(
      fromLatitude: corner.latitude,
      fromLongitude: corner.longitude,
      toLatitude: 27.7 + 200 / _Ride.metresPerDegree,
      toLongitude: 85.3,
    );
    expect(cornerError, lessThan(6));
  });

  group('stops', () {
    TrackFilter rideStopRide({required int standS, bool? movingHint}) {
      final filter = TrackFilter();
      var s = 0;
      for (; s <= 10; s++) {
        filter.add(
          fix: _Ride.north(second: s, metres: s * 10.0),
        );
      }
      for (var i = 0; i < standS; i++, s++) {
        filter.add(
          fix: _Ride.north(
            second: s,
            metres: 100 + (i.isEven ? 4 : -4),
            eastMetres: i.isEven ? 3 : -3,
            speedMps: 0.4,
          ),
          moving: movingHint,
        );
      }
      for (var i = 1; i <= 10; i++, s++) {
        filter.add(
          fix: _Ride.north(second: s, metres: 100 + i * 10.0),
        );
      }
      return filter;
    }

    test('a long stand is recorded with its start, end and place', () {
      final filter = rideStopRide(standS: 60);
      final stop = filter.track.stops.single;
      expect(stop.start, 11000);
      expect(stop.end, 72000);
      expect(stop.durationS, 61);
      expect(
        GeoMath.haversineM(
          fromLatitude: stop.latitude,
          fromLongitude: stop.longitude,
          toLatitude: 27.7 + 100 / _Ride.metresPerDegree,
          toLongitude: 85.3,
        ),
        lessThan(3),
      );
    });

    test('GPS drift while stopped adds no distance', () {
      final filter = rideStopRide(standS: 120);
      expect(filter.distanceM, closeTo(200, 4));
    });

    test('the line continues from the stop to the next moving fix', () {
      final filter = rideStopRide(standS: 60);
      final points = filter.track.points;
      final resume = points.indexWhere(
        (p) => p.t == filter.track.stops.single.end,
      );
      expect(points[resume - 1].t, 10000);
      expect(
        GeoMath.between(a: points[resume - 1], b: points[resume]),
        closeTo(20, 3),
      );
    });

    test('a short pause is not a stop but still adds no drift', () {
      final filter = rideStopRide(standS: 10);
      expect(filter.track.stops, isEmpty);
      expect(filter.distanceM, closeTo(200, 4));
    });

    test(
      'the vehicle speed hint holds the track even with noisy GPS speed',
      () {
        final filter = TrackFilter()
          ..add(fix: _Ride.north(second: 0, metres: 0));
        for (var s = 1; s <= 30; s++) {
          filter.add(
            fix: _Ride.north(second: s, metres: s.isEven ? 15 : 0),
            moving: false,
          );
        }
        expect(filter.stopped, isTrue);
        expect(filter.distanceM, 0);
      },
    );

    test('an open stop at the end of the ride is not recorded', () {
      final filter = TrackFilter()..add(fix: _Ride.north(second: 0, metres: 0));
      for (var s = 1; s <= 40; s++) {
        filter.add(fix: _Ride.north(second: s, metres: 0, speedMps: 0));
      }
      expect(filter.stopped, isTrue);
      expect(filter.until(t: 40000).stops, isEmpty);
    });
  });

  test('until trims points, stops and distance at the cutoff', () {
    final filter = TrackFilter();
    for (var s = 0; s <= 20; s++) {
      filter.add(
        fix: _Ride.north(second: s, metres: s * 10.0),
      );
    }
    final track = filter.until(t: 10000);
    expect(track.points.last.t, 10000);
    expect(track.distanceM, closeTo(100, 3));
  });
}
