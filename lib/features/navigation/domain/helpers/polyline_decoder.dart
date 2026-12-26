import '../entities/geo_point.dart';

abstract final class PolylineDecoder {
  static const int valhallaPrecision = 6;

  static List<GeoPoint> decode({
    required String encoded,
    int precision = valhallaPrecision,
  }) {
    final scale = _pow10(precision);
    final points = <GeoPoint>[];
    var index = 0;
    var latitude = 0;
    var longitude = 0;
    while (index < encoded.length) {
      final lat = _next(encoded: encoded, index: index);
      index = lat.$2;
      final lon = _next(encoded: encoded, index: index);
      index = lon.$2;
      latitude += lat.$1;
      longitude += lon.$1;
      points.add(
        GeoPoint(latitude: latitude / scale, longitude: longitude / scale),
      );
    }
    return points;
  }

  static (int, int) _next({required String encoded, required int index}) {
    var result = 0;
    var shift = 0;
    var cursor = index;
    int chunk;
    do {
      if (cursor >= encoded.length) {
        throw const FormatException('Truncated polyline');
      }
      chunk = encoded.codeUnitAt(cursor++) - 63;
      if (chunk < 0 || chunk > 63) {
        throw const FormatException('Invalid polyline character');
      }
      result |= (chunk & 0x1f) << shift;
      shift += 5;
    } while (chunk >= 0x20);
    return ((result & 1) != 0 ? ~(result >> 1) : result >> 1, cursor);
  }

  static double _pow10(int exponent) {
    var value = 1.0;
    for (var i = 0; i < exponent; i++) {
      value *= 10;
    }
    return value;
  }
}
