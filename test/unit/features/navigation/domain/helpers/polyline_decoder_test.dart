import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/helpers/polyline_decoder.dart';

import '../../support/polyline_encoder.dart';

void main() {
  test('decodes the reference polyline at precision 5', () {
    final points = PolylineDecoder.decode(
      encoded: '_p~iF~ps|U_ulLnnqC_mqNvxq`@',
      precision: 5,
    );
    expect(points, const [
      GeoPoint(latitude: 38.5, longitude: -120.2),
      GeoPoint(latitude: 40.7, longitude: -120.95),
      GeoPoint(latitude: 43.252, longitude: -126.453),
    ]);
  });

  test('decodes a Valhalla shape at precision 6', () {
    final points = PolylineDecoder.decode(encoded: '{}~ys@o{vuaDs@`AgAd@gDm@');
    expect(points, hasLength(4));
    expect(points.first.latitude, closeTo(27.7048, 0.001));
    expect(points.first.longitude, closeTo(85.3071, 0.001));
  });

  test('round trips negative and positive coordinates', () {
    const input = [
      GeoPoint(latitude: -33.868819, longitude: 151.209296),
      GeoPoint(latitude: -33.868812, longitude: 151.209301),
      GeoPoint(latitude: 51.5, longitude: -0.12),
    ];
    final output = PolylineDecoder.decode(
      encoded: PolylineEncoder.encode(points: input),
    );
    for (var i = 0; i < input.length; i++) {
      expect(output[i].latitude, closeTo(input[i].latitude, 1e-6));
      expect(output[i].longitude, closeTo(input[i].longitude, 1e-6));
    }
  });

  test('an empty string has no points', () {
    expect(PolylineDecoder.decode(encoded: ''), isEmpty);
  });

  test('a truncated string is rejected', () {
    expect(
      () => PolylineDecoder.decode(encoded: '_p~iF~ps|U_'),
      throwsFormatException,
    );
  });

  test('a character outside the alphabet is rejected', () {
    expect(
      () => PolylineDecoder.decode(encoded: '\u0001abc'),
      throwsFormatException,
    );
  });
}
