import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/entities/nav_route.dart';
import 'package:saddle/features/navigation/domain/entities/route_maneuver.dart';

abstract final class TestRoutes {
  static const double stepDegrees = 0.001;
  static const double stepM = 111.195;

  static GeoPoint point(int index, {double lonOffset = 0}) =>
      GeoPoint(latitude: 27 + index * stepDegrees, longitude: 85 + lonOffset);

  static NavRoute meridian() => NavRoute(
    shape: [for (var i = 0; i <= 10; i++) point(i)],
    maneuvers: const [
      RouteManeuver(
        maneuver: Maneuver.straight,
        instruction: 'Drive north.',
        beginIndex: 0,
        lengthM: 556,
        durationS: 60,
      ),
      RouteManeuver(
        maneuver: Maneuver.left,
        instruction: 'Turn left onto Ring Road.',
        beginIndex: 5,
        lengthM: 556,
        durationS: 60,
      ),
      RouteManeuver(
        maneuver: Maneuver.destination,
        instruction: 'Your destination is on the right.',
        beginIndex: 10,
        lengthM: 0,
        durationS: 0,
      ),
    ],
    distanceM: 1112,
    durationS: 120,
  );
}
