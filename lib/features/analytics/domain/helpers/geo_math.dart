import 'dart:math' as math;

import '../entities/route_point.dart';

abstract final class GeoMath {
  static const double earthRadiusM = 6371008.8;

  static double haversineM({
    required double fromLatitude,
    required double fromLongitude,
    required double toLatitude,
    required double toLongitude,
  }) {
    final phi1 = _radians(fromLatitude);
    final phi2 = _radians(toLatitude);
    final dPhi = _radians(toLatitude - fromLatitude);
    final dLambda = _radians(toLongitude - fromLongitude);
    final sinPhi = math.sin(dPhi / 2);
    final sinLambda = math.sin(dLambda / 2);
    final a =
        sinPhi * sinPhi +
        math.cos(phi1) * math.cos(phi2) * sinLambda * sinLambda;
    return 2 * earthRadiusM * math.asin(math.min(1, math.sqrt(a)));
  }

  static double between({required RoutePoint a, required RoutePoint b}) =>
      haversineM(
        fromLatitude: a.latitude,
        fromLongitude: a.longitude,
        toLatitude: b.latitude,
        toLongitude: b.longitude,
      );

  static double pathM({required List<RoutePoint> points}) {
    var total = 0.0;
    for (var i = 1; i < points.length; i++) {
      total += between(a: points[i - 1], b: points[i]);
    }
    return total;
  }

  static double _radians(double degrees) => degrees * math.pi / 180;
}
