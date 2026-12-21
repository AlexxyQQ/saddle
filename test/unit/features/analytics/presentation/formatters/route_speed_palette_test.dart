import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/domain/entities/route_point.dart';
import 'package:saddle/features/analytics/presentation/formatters/route_speed_palette.dart';

void main() {
  const slow = Color(0xFF0000FF);
  const fast = Color(0xFFFF0000);
  const palette = RouteSpeedPalette(colors: [slow, fast], maxKmh: 60);

  RoutePoint at(int i, double kmh) => RoutePoint(
    t: i,
    latitude: 27.7 + i / 1e4,
    longitude: 85.3,
    speedKmh: kmh,
  );

  test(
    'standing still is the slow colour and the scale top is the fast one',
    () {
      expect(palette.colorAt(kmh: 0), slow);
      expect(palette.colorAt(kmh: 60), fast);
    },
  );

  test('speeds beyond the scale clamp to its ends', () {
    expect(palette.colorAt(kmh: -5), slow);
    expect(palette.colorAt(kmh: 200), fast);
  });

  test('colours get steadily warmer as speed rises', () {
    final reds = [
      for (var kmh = 0.0; kmh <= 60; kmh += 5) palette.colorAt(kmh: kmh).r,
    ];
    for (var i = 1; i < reds.length; i++) {
      expect(reds[i], greaterThanOrEqualTo(reds[i - 1]));
    }
    expect(palette.colorAt(kmh: 30).r, closeTo(0.5, 0.05));
  });

  test('a multi-stop palette passes through its middle colour', () {
    const green = Color(0xFF00FF00);
    const three = RouteSpeedPalette(colors: [slow, green, fast], maxKmh: 60);
    final middle = three.colorAt(kmh: 30);
    expect(middle.g, greaterThan(0.9));
  });

  test('segments merge equal-speed runs and stay connected', () {
    final route = [at(0, 10), at(1, 10), at(2, 10), at(3, 55), at(4, 55)];
    final segments = palette.segments(route: route);
    expect(segments, hasLength(3));
    expect(segments.first.points, hasLength(3));
    for (var i = 1; i < segments.length; i++) {
      expect(segments[i].points.first, segments[i - 1].points.last);
    }
    expect(segments.last.color, palette.colorAt(kmh: 55));
  });

  test('a route with one point has no segments', () {
    expect(palette.segments(route: [at(0, 10)]), isEmpty);
  });

  test('the scale rounds the 95th percentile up to ten km/h', () {
    final route = [for (var i = 0; i < 100; i++) at(i, i < 99 ? 42 : 120)];
    expect(RouteSpeedPalette.scaleFor(route: route), 50);
    expect(RouteSpeedPalette.scaleFor(route: [at(0, 5)]), 20);
  });
}
