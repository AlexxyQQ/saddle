import 'dart:math' as math;

import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../../../../core/services/vehicle/domain/enums/maneuver.dart';
import '../entities/geo_point.dart';
import '../entities/nav_route.dart';
import '../entities/route_progress.dart';
import 'route_geometry.dart';
import 'route_match.dart';

class RouteTracker {
  RouteTracker({required NavRoute route})
    : _route = route,
      _cumulative = _lengths(route.shape);

  static const int lookBehind = 3;
  static const int lookAhead = 80;
  static const double wideSearchM = 150;
  static const double passedM = 1;
  static const double arrivalM = 25;
  static const double arrivalMaxM = 60;

  final NavRoute _route;
  final List<double> _cumulative;
  int _hint = 0;

  double get totalM => _cumulative.isEmpty ? 0 : _cumulative.last;

  static bool arrived({
    required double remainingM,
    required double accuracyM,
  }) => remainingM <= math.min(arrivalMaxM, math.max(arrivalM, accuracyM));

  RouteProgress project({required GeoPoint position}) {
    final shape = _route.shape;
    if (shape.length < 2) {
      final lateral = shape.isEmpty
          ? 0.0
          : RouteGeometry.distanceM(a: position, b: shape.first);
      return RouteProgress(
        segment: 0,
        alongM: 0,
        lateralM: lateral,
        remainingM: lateral,
      );
    }
    final last = shape.length - 2;
    final from = math.max(0, _hint - lookBehind);
    final to = math.min(last, _hint + lookAhead);
    var best = _scan(position: position, from: from, to: to);
    if (best.lateral > wideSearchM && (from > 0 || to < last)) {
      final wide = _scan(position: position, from: 0, to: last);
      if (wide.lateral < best.lateral) {
        best = wide;
      }
    }
    _hint = best.segment;
    final along =
        _cumulative[best.segment] +
        best.t * (_cumulative[best.segment + 1] - _cumulative[best.segment]);
    return RouteProgress(
      segment: best.segment,
      alongM: along,
      lateralM: best.lateral,
      remainingM: math.max(0, totalM - along),
    );
  }

  NavStep stepFor({required RouteProgress progress}) {
    final maneuvers = _route.maneuvers;
    final remaining = progress.remainingM;
    final eta = totalM <= 0
        ? 0
        : (_route.durationS * remaining / totalM).round();
    if (maneuvers.isEmpty) {
      return NavStep(
        distanceToTurnM: remaining.round(),
        etaSeconds: eta,
        distanceLeftM: remaining.round(),
        maneuver: Maneuver.destination,
        instruction: '',
      );
    }
    final next =
        maneuvers
            .where((m) => _startM(m.beginIndex) > progress.alongM + passedM)
            .firstOrNull ??
        maneuvers.last;
    return NavStep(
      distanceToTurnM: math
          .max(0, _startM(next.beginIndex) - progress.alongM)
          .round(),
      etaSeconds: eta,
      distanceLeftM: remaining.round(),
      maneuver: next.maneuver,
      instruction: next.instruction,
    );
  }

  double _startM(int index) =>
      _cumulative[index.clamp(0, _cumulative.length - 1)];

  RouteMatch _scan({
    required GeoPoint position,
    required int from,
    required int to,
  }) {
    final shape = _route.shape;
    var best = const RouteMatch(segment: 0, t: 0, lateral: double.infinity);
    for (var i = from; i <= to; i++) {
      final (t, lateral) = RouteGeometry.project(
        position: position,
        from: shape[i],
        to: shape[i + 1],
      );
      if (lateral < best.lateral) {
        best = RouteMatch(segment: i, t: t, lateral: lateral);
      }
    }
    return best;
  }

  static List<double> _lengths(List<GeoPoint> shape) {
    final lengths = <double>[];
    var total = 0.0;
    for (var i = 0; i < shape.length; i++) {
      if (i > 0) {
        total += RouteGeometry.distanceM(a: shape[i - 1], b: shape[i]);
      }
      lengths.add(total);
    }
    return lengths;
  }
}
