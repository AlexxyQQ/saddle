import 'package:saddle/features/navigation/domain/entities/geo_point.dart';

abstract final class PolylineEncoder {
  static String encode({required List<GeoPoint> points, int precision = 6}) {
    final scale = _scale(precision);
    final out = StringBuffer();
    var lastLat = 0;
    var lastLon = 0;
    for (final point in points) {
      final lat = (point.latitude * scale).round();
      final lon = (point.longitude * scale).round();
      _write(out, lat - lastLat);
      _write(out, lon - lastLon);
      lastLat = lat;
      lastLon = lon;
    }
    return out.toString();
  }

  static void _write(StringBuffer out, int value) {
    var v = value < 0 ? ~(value << 1) : value << 1;
    while (v >= 0x20) {
      out.writeCharCode((0x20 | (v & 0x1f)) + 63);
      v >>= 5;
    }
    out.writeCharCode(v + 63);
  }

  static double _scale(int precision) {
    var scale = 1.0;
    for (var i = 0; i < precision; i++) {
      scale *= 10;
    }
    return scale;
  }
}
