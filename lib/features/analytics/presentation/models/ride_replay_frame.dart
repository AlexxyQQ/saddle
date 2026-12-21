import 'package:flutter/foundation.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/entities/route_point.dart';

@immutable
class RideReplayFrame {
  const RideReplayFrame({
    required this.elapsedMs,
    required this.durationMs,
    required this.position,
    required this.speedKmh,
    required this.headingDeg,
    required this.travelled,
  });

  final int elapsedMs;
  final int durationMs;
  final LatLng position;
  final double speedKmh;
  final double headingDeg;
  final List<RoutePoint> travelled;

  double get progress =>
      durationMs <= 0 ? 0 : (elapsedMs / durationMs).clamp(0.0, 1.0);

  bool get finished => elapsedMs >= durationMs;
}
