import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/ride_sample.dart';
import '../../domain/entities/route_point.dart';
import 'ride_replay_frame.dart';

@immutable
class RideReplay {
  const RideReplay({
    required this.route,
    required this.speeds,
    required this.headings,
  });

  factory RideReplay.from({
    required List<RoutePoint> route,
    List<RideSample> samples = const [],
  }) {
    final ordered = byTime(route: route);
    final headings = <double>[];
    var heading = 0.0;
    for (var i = 1; i < ordered.length; i++) {
      final a = LatLng(ordered[i - 1].latitude, ordered[i - 1].longitude);
      final b = LatLng(ordered[i].latitude, ordered[i].longitude);
      if (a != b) {
        heading = (distance.bearing(a, b) + 360) % 360;
      }
      headings.add(heading);
    }
    return RideReplay(
      route: ordered,
      speeds: speedTrack(route: ordered, samples: samples),
      headings: headings,
    );
  }

  static const Distance distance = Distance();
  static const String emptyRoute = 'RideReplay has no route points';

  final List<RoutePoint> route;
  final List<({int t, double kmh})> speeds;
  final List<double> headings;

  int get startMs => route.isEmpty ? 0 : route.first.t;

  int get durationMs => route.length < 2 ? 0 : route.last.t - route.first.t;

  bool get playable => route.length > 1 && durationMs > 0;

  static List<RoutePoint> byTime({required List<RoutePoint> route}) {
    final indexed = [for (var i = 0; i < route.length; i++) (i, route[i])]
      ..sort((a, b) {
        final byT = a.$2.t.compareTo(b.$2.t);
        return byT != 0 ? byT : a.$1.compareTo(b.$1);
      });
    return [for (final (_, point) in indexed) point];
  }

  static List<({int t, double kmh})> speedTrack({
    required List<RoutePoint> route,
    required List<RideSample> samples,
  }) {
    final fallback = [
      for (final point in route) (t: point.t, kmh: point.speedKmh),
    ];
    if (route.isEmpty) {
      return fallback;
    }
    final start = route.first.t;
    final end = route.last.t;
    final measured = [
      for (final sample in samples)
        if (sample.speedKmh case final kmh?)
          if (sample.t >= start && sample.t <= end)
            (t: sample.t, kmh: kmh.toDouble()),
    ]..sort((a, b) => a.t.compareTo(b.t));
    return measured.length > 1 ? measured : fallback;
  }

  static double speedAt({
    required List<({int t, double kmh})> speeds,
    required int t,
  }) {
    if (speeds.isEmpty) {
      return 0;
    }
    if (t <= speeds.first.t) {
      return speeds.first.kmh;
    }
    if (t >= speeds.last.t) {
      return speeds.last.kmh;
    }
    var low = 0;
    var high = speeds.length - 1;
    while (high - low > 1) {
      final mid = (low + high) ~/ 2;
      if (speeds[mid].t <= t) {
        low = mid;
      } else {
        high = mid;
      }
    }
    final a = speeds[low];
    final b = speeds[high];
    final span = b.t - a.t;
    final fraction = span <= 0 ? 1.0 : (t - a.t) / span;
    return a.kmh + (b.kmh - a.kmh) * fraction;
  }

  int segmentAt({required int t}) {
    var low = 0;
    var high = route.length - 1;
    while (high - low > 1) {
      final mid = (low + high) ~/ 2;
      if (route[mid].t <= t) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  int clampElapsed({required int elapsedMs}) => elapsedMs.clamp(0, durationMs);

  RideReplayFrame at({required int elapsedMs}) {
    if (route.isEmpty) {
      throw StateError(emptyRoute);
    }
    final elapsed = clampElapsed(elapsedMs: elapsedMs);
    final time = startMs + elapsed;
    final speed = speedAt(speeds: speeds, t: time);
    if (route.length == 1) {
      final only = route.single;
      return RideReplayFrame(
        elapsedMs: elapsed,
        durationMs: durationMs,
        position: LatLng(only.latitude, only.longitude),
        speedKmh: speed,
        headingDeg: 0,
        travelled: [only],
      );
    }
    final index = segmentAt(t: time);
    final a = route[index];
    final b = route[index + 1];
    final span = b.t - a.t;
    final fraction = span <= 0 ? 1.0 : ((time - a.t) / span).clamp(0.0, 1.0);
    final latitude = a.latitude + (b.latitude - a.latitude) * fraction;
    final longitude = a.longitude + (b.longitude - a.longitude) * fraction;
    return RideReplayFrame(
      elapsedMs: elapsed,
      durationMs: durationMs,
      position: LatLng(latitude, longitude),
      speedKmh: speed,
      headingDeg: headings[index],
      travelled: route.sublist(0, index + 1)
        ..add(
          RoutePoint(
            t: time,
            latitude: latitude,
            longitude: longitude,
            speedKmh: a.speedKmh + (b.speedKmh - a.speedKmh) * fraction,
          ),
        ),
    );
  }
}
