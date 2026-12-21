import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/analytics/domain/entities/route_point.dart';
import 'package:saddle/features/analytics/domain/helpers/geo_math.dart';

void main() {
  test('one degree of latitude is about 111.2 km', () {
    expect(
      GeoMath.haversineM(
        fromLatitude: 0,
        fromLongitude: 0,
        toLatitude: 1,
        toLongitude: 0,
      ),
      closeTo(111195, 5),
    );
  });

  test('a known city pair matches the great-circle distance', () {
    expect(
      GeoMath.haversineM(
        fromLatitude: 27.7172,
        fromLongitude: 85.3240,
        toLatitude: 28.2096,
        toLongitude: 83.9856,
      ),
      closeTo(142000, 1500),
    );
  });

  test('the same point is zero metres away', () {
    expect(
      GeoMath.haversineM(
        fromLatitude: 27.7,
        fromLongitude: 85.3,
        toLatitude: 27.7,
        toLongitude: 85.3,
      ),
      0,
    );
  });

  test('a path sums each leg instead of the straight line', () {
    const points = [
      RoutePoint(t: 0, latitude: 0, longitude: 0, speedKmh: 0),
      RoutePoint(t: 1, latitude: 0.001, longitude: 0, speedKmh: 0),
      RoutePoint(t: 2, latitude: 0.001, longitude: 0.001, speedKmh: 0),
    ];
    expect(GeoMath.pathM(points: points), closeTo(222.4, 0.5));
    expect(
      GeoMath.between(a: points.first, b: points.last),
      closeTo(157.3, 0.5),
    );
  });
}
