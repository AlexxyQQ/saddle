import 'dart:math' as math;

import '../entities/geo_point.dart';

abstract final class RouteGeometry {
  static const double earthRadiusM = 6371008.8;
  static const double metersPerDegree = earthRadiusM * math.pi / 180;

  static double distanceM({required GeoPoint a, required GeoPoint b}) {
    final phi1 = _radians(a.latitude);
    final phi2 = _radians(b.latitude);
    final dPhi = _radians(b.latitude - a.latitude);
    final dLambda = _radians(b.longitude - a.longitude);
    final h =
        math.pow(math.sin(dPhi / 2), 2) +
        math.cos(phi1) * math.cos(phi2) * math.pow(math.sin(dLambda / 2), 2);
    return 2 * earthRadiusM * math.asin(math.min(1, math.sqrt(h)));
  }

  static double bearing({required GeoPoint from, required GeoPoint to}) {
    final phi1 = _radians(from.latitude);
    final phi2 = _radians(to.latitude);
    final dLambda = _radians(to.longitude - from.longitude);
    final y = math.sin(dLambda) * math.cos(phi2);
    final x =
        math.cos(phi1) * math.sin(phi2) -
        math.sin(phi1) * math.cos(phi2) * math.cos(dLambda);
    return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
  }

  static double turnDegrees({required double before, required double after}) {
    final delta = (after - before + 540) % 360 - 180;
    return delta == -180 ? 180 : delta;
  }

  static (double, double) project({
    required GeoPoint position,
    required GeoPoint from,
    required GeoPoint to,
  }) {
    final cosine = math.cos(_radians(position.latitude));
    final ax = (from.longitude - position.longitude) * metersPerDegree * cosine;
    final ay = (from.latitude - position.latitude) * metersPerDegree;
    final bx = (to.longitude - position.longitude) * metersPerDegree * cosine;
    final by = (to.latitude - position.latitude) * metersPerDegree;
    final dx = bx - ax;
    final dy = by - ay;
    final lengthSquared = dx * dx + dy * dy;
    final t = lengthSquared == 0
        ? 0.0
        : (-(ax * dx + ay * dy) / lengthSquared).clamp(0.0, 1.0);
    final px = ax + t * dx;
    final py = ay + t * dy;
    return (t, math.sqrt(px * px + py * py));
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}
