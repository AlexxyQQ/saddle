import 'package:freezed_annotation/freezed_annotation.dart';

import 'geo_point.dart';
import 'route_maneuver.dart';

part 'nav_route.freezed.dart';

@freezed
abstract class NavRoute with _$NavRoute {
  const factory NavRoute({
    required List<GeoPoint> shape,
    required List<RouteManeuver> maneuvers,
    required int distanceM,
    required int durationS,
  }) = _NavRoute;
}
