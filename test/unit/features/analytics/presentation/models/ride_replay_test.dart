import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/domain/entities/ride_sample.dart';
import 'package:saddle/features/analytics/domain/entities/route_point.dart';
import 'package:saddle/features/analytics/presentation/models/ride_replay.dart';

void main() {
  const route = [
    RoutePoint(t: 1000, latitude: 27, longitude: 85, speedKmh: 10),
    RoutePoint(t: 11000, latitude: 27.01, longitude: 85, speedKmh: 30),
    RoutePoint(t: 21000, latitude: 27.01, longitude: 85.02, speedKmh: 20),
  ];

  test('interpolates position, speed and heading at a ride time', () {
    final frame = RideReplay.from(route: route).at(elapsedMs: 5000);

    expect(frame.position.latitude, closeTo(27.005, 1e-9));
    expect(frame.position.longitude, closeTo(85, 1e-9));
    expect(frame.speedKmh, closeTo(20, 1e-9));
    expect(frame.headingDeg, closeTo(0, 0.1));
    expect(frame.progress, 0.25);
    expect(frame.finished, isFalse);
  });

  test('travelled path ends at the marker', () {
    final frame = RideReplay.from(route: route).at(elapsedMs: 15000);

    expect(frame.travelled.length, 3);
    expect(frame.travelled.last.latitude, frame.position.latitude);
    expect(frame.travelled.last.longitude, frame.position.longitude);
    expect(frame.headingDeg, closeTo(90, 0.1));
  });

  test('clamps the elapsed time to the ride', () {
    final replay = RideReplay.from(route: route);

    expect(replay.at(elapsedMs: -5).position.latitude, 27);
    final end = replay.at(elapsedMs: 99000);
    expect(end.position.longitude, 85.02);
    expect(end.elapsedMs, 20000);
    expect(end.finished, isTrue);
  });

  test('orders route points by ride time', () {
    final replay = RideReplay.from(route: route.reversed.toList());

    expect(replay.route, route);
    expect(replay.durationMs, 20000);
  });

  test('prefers speeds measured by the vehicle', () {
    final replay = RideReplay.from(
      route: route,
      samples: const [
        RideSample(t: 1000, speedKmh: 40),
        RideSample(t: 3000),
        RideSample(t: 11000, speedKmh: 60),
      ],
    );

    expect(replay.at(elapsedMs: 5000).speedKmh, 50);
  });

  test('cannot play without two points apart in time', () {
    expect(RideReplay.from(route: const []).playable, isFalse);
    expect(RideReplay.from(route: [route.first]).playable, isFalse);
    expect(
      RideReplay.from(route: [route.first, route.first]).playable,
      isFalse,
    );
    expect(
      () => RideReplay.from(route: const []).at(elapsedMs: 0),
      throwsStateError,
    );
    expect(
      RideReplay.from(route: [route.first]).at(elapsedMs: 5).position.latitude,
      27,
    );
  });
}
