import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

@immutable
class RideMapViewport {
  const RideMapViewport({required this.content, required this.limit});

  factory RideMapViewport.around({
    required List<LatLng> points,
    double paddingM = defaultPaddingM,
  }) {
    final content = LatLngBounds.fromPoints(points);
    return RideMapViewport(
      content: content,
      limit: expand(bounds: content, meters: paddingM),
    );
  }

  static const double defaultPaddingM = 3000;
  static const double metersPerDegree = 111320;
  static const double maxLatitude = 85;
  static const double maxLongitude = 180;
  static const double minCosine = 0.01;
  static const double tileSize = 256;
  static const double floorZoom = 3;
  static const double fitMaxZoom = 17;
  static const double maxZoom = 19;
  static const double fitPadding = 32;

  final LatLngBounds content;
  final LatLngBounds limit;

  static LatLngBounds expand({
    required LatLngBounds bounds,
    required double meters,
  }) {
    final latitudePad = meters / metersPerDegree;
    final cosine = math
        .cos(bounds.center.latitude * math.pi / 180)
        .abs()
        .clamp(minCosine, 1.0);
    final longitudePad = meters / (metersPerDegree * cosine);
    return LatLngBounds(
      LatLng(
        (bounds.south - latitudePad).clamp(-maxLatitude, maxLatitude),
        (bounds.west - longitudePad).clamp(-maxLongitude, maxLongitude),
      ),
      LatLng(
        (bounds.north + latitudePad).clamp(-maxLatitude, maxLatitude),
        (bounds.east + longitudePad).clamp(-maxLongitude, maxLongitude),
      ),
    );
  }

  static double mercatorY({required double latitude}) {
    final radians = latitude.clamp(-maxLatitude, maxLatitude) * math.pi / 180;
    return (1 - math.log(math.tan(radians) + 1 / math.cos(radians)) / math.pi) /
        2;
  }

  double minZoom({
    required double width,
    required double height,
    double padding = fitPadding,
  }) {
    final usableWidth = width - padding * 2;
    final usableHeight = height - padding * 2;
    if (!usableWidth.isFinite ||
        !usableHeight.isFinite ||
        usableWidth <= 0 ||
        usableHeight <= 0) {
      return floorZoom;
    }
    final spanX = (limit.east - limit.west) / 360;
    final spanY =
        (mercatorY(latitude: limit.south) - mercatorY(latitude: limit.north))
            .abs();
    final zoomX = spanX <= 0
        ? fitMaxZoom
        : math.log(usableWidth / (tileSize * spanX)) / math.ln2;
    final zoomY = spanY <= 0
        ? fitMaxZoom
        : math.log(usableHeight / (tileSize * spanY)) / math.ln2;
    return math.min(zoomX, zoomY).clamp(floorZoom, fitMaxZoom);
  }
}
