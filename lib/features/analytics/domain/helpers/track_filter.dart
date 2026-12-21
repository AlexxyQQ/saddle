import 'dart:math' as math;

import '../entities/geo_fix.dart';
import '../entities/ride_stop.dart';
import '../entities/ride_track.dart';
import '../entities/route_point.dart';
import '../enums/fix_verdict.dart';
import 'geo_math.dart';

class TrackFilter {
  TrackFilter();

  static const double maxAccuracyM = 25;
  static const double unknownAccuracyM = 10;
  static const double maxSpeedMps = 45;
  static const double processNoiseMps = 3;
  static const double stopSpeedMps = 1;
  static const double resumeSpeedMps = 1.5;
  static const double stopRadiusM = 12;
  static const int minStopMs = 20000;
  static const int resetAfterJumps = 5;

  final _points = <RoutePoint>[];
  final _cumulativeM = <double>[];
  final _stops = <RideStop>[];
  double? _latitude;
  double? _longitude;
  double _variance = 0;
  int? _filteredAt;
  int _jumps = 0;
  RoutePoint? _anchor;
  int? _slowSince;
  bool _stopped = false;

  double get distanceM => _cumulativeM.lastOrNull ?? 0;

  bool get stopped => _stopped;

  RoutePoint? get last => _points.lastOrNull;

  RideTrack get track => RideTrack(
    points: List.unmodifiable(_points),
    stops: List.unmodifiable(_stops),
    distanceM: distanceM,
    stopped: _stopped,
  );

  RideTrack until({required int t}) {
    final count = _points.lastIndexWhere((point) => point.t <= t) + 1;
    return RideTrack(
      points: List.unmodifiable(_points.take(count)),
      stops: List.unmodifiable(_stops.where((stop) => stop.end <= t)),
      distanceM: count == 0 ? 0 : _cumulativeM[count - 1],
    );
  }

  FixVerdict add({required GeoFix fix, bool? moving}) {
    final previousAt = _filteredAt;
    if (previousAt != null && fix.t <= previousAt) {
      return FixVerdict.stale;
    }
    final accuracy = fix.accuracyM > 0 ? fix.accuracyM : unknownAccuracyM;
    if (!accuracy.isFinite ||
        accuracy > maxAccuracyM ||
        !fix.latitude.isFinite ||
        !fix.longitude.isFinite) {
      return FixVerdict.inaccurate;
    }
    final reference = _anchor ?? _points.lastOrNull;
    if (reference != null &&
        _isJump(fix: fix, accuracy: accuracy, reference: reference)) {
      _jumps++;
      if (_jumps < resetAfterJumps) {
        return FixVerdict.jump;
      }
      _restart(fix: fix, accuracy: accuracy);
      return FixVerdict.accepted;
    }
    _jumps = 0;
    final (latitude, longitude) = _smooth(fix: fix, accuracy: accuracy);
    final speed = _speed(
      fix: fix,
      latitude: latitude,
      longitude: longitude,
      previousAt: previousAt,
    );
    final point = RoutePoint(
      t: fix.t,
      latitude: latitude,
      longitude: longitude,
      speedKmh: speed * 3.6,
      accuracyM: accuracy,
    );
    final anchor = _anchor;
    if (anchor != null) {
      final away = GeoMath.between(a: anchor, b: point);
      final resumed =
          moving ??
          (speed >= resumeSpeedMps && away >= math.max(stopRadiusM, accuracy));
      if (!resumed) {
        if (!_stopped && fix.t - _slowSince! >= minStopMs) {
          _stopped = true;
        }
        return FixVerdict.held;
      }
      if (_stopped) {
        _stops.add(
          RideStop(
            start: _slowSince!,
            end: fix.t,
            latitude: anchor.latitude,
            longitude: anchor.longitude,
          ),
        );
      }
      _anchor = null;
      _slowSince = null;
      _stopped = false;
      _append(point: point, count: true);
      return FixVerdict.accepted;
    }
    final previous = _points.lastOrNull;
    if (!(moving ?? speed >= stopSpeedMps)) {
      _slowSince = fix.t;
      if (previous != null) {
        _anchor = previous;
        return FixVerdict.held;
      }
      _anchor = point;
    }
    _append(point: point, count: true);
    return FixVerdict.accepted;
  }

  bool _isJump({
    required GeoFix fix,
    required double accuracy,
    required RoutePoint reference,
  }) {
    final dtS = (fix.t - reference.t) / 1000;
    final away = GeoMath.haversineM(
      fromLatitude: reference.latitude,
      fromLongitude: reference.longitude,
      toLatitude: fix.latitude,
      toLongitude: fix.longitude,
    );
    final slack = accuracy + (reference.accuracyM ?? 0);
    return away - slack > maxSpeedMps * math.max(dtS, 1);
  }

  (double, double) _smooth({required GeoFix fix, required double accuracy}) {
    final latitude = _latitude;
    final longitude = _longitude;
    final at = _filteredAt;
    _filteredAt = fix.t;
    if (latitude == null || longitude == null || at == null) {
      _latitude = fix.latitude;
      _longitude = fix.longitude;
      _variance = accuracy * accuracy;
      return (fix.latitude, fix.longitude);
    }
    final dtS = (fix.t - at) / 1000;
    final noise = math.max(processNoiseMps, fix.speedMps ?? 0);
    _variance += dtS * noise * noise;
    final gain = _variance / (_variance + accuracy * accuracy);
    final nextLatitude = latitude + gain * (fix.latitude - latitude);
    final nextLongitude = longitude + gain * (fix.longitude - longitude);
    _variance *= 1 - gain;
    _latitude = nextLatitude;
    _longitude = nextLongitude;
    return (nextLatitude, nextLongitude);
  }

  double _speed({
    required GeoFix fix,
    required double latitude,
    required double longitude,
    required int? previousAt,
  }) {
    final reported = fix.speedMps;
    if (reported != null && reported >= 0 && reported.isFinite) {
      return reported;
    }
    final previous = _points.lastOrNull;
    if (previous == null || previousAt == null || fix.t <= previous.t) {
      return 0;
    }
    return GeoMath.haversineM(
          fromLatitude: previous.latitude,
          fromLongitude: previous.longitude,
          toLatitude: latitude,
          toLongitude: longitude,
        ) /
        ((fix.t - previous.t) / 1000);
  }

  void _restart({required GeoFix fix, required double accuracy}) {
    _jumps = 0;
    _latitude = null;
    _longitude = null;
    _filteredAt = null;
    _anchor = null;
    _slowSince = null;
    _stopped = false;
    final (latitude, longitude) = _smooth(fix: fix, accuracy: accuracy);
    final speed = fix.speedMps;
    _append(
      point: RoutePoint(
        t: fix.t,
        latitude: latitude,
        longitude: longitude,
        speedKmh: speed != null && speed >= 0 ? speed * 3.6 : 0,
        accuracyM: accuracy,
      ),
      count: false,
    );
  }

  void _append({required RoutePoint point, required bool count}) {
    final previous = _points.lastOrNull;
    final step = count && previous != null
        ? GeoMath.between(a: previous, b: point)
        : 0.0;
    _points.add(point);
    _cumulativeM.add(distanceM + step);
  }
}
