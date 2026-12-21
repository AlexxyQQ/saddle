import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:latlong2/latlong.dart';

@immutable
class RouteSegment {
  const RouteSegment({required this.points, required this.color});

  final List<LatLng> points;
  final Color color;
}
