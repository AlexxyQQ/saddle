import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:saddle/features/analytics/presentation/models/ride_map_viewport.dart';

void main() {
  const distance = Distance();

  test('limits panning to about 3 km around the content', () {
    final viewport = RideMapViewport.around(
      points: const [LatLng(27.70, 85.30), LatLng(27.72, 85.34)],
    );

    expect(
      distance(const LatLng(27.70, 85.30), LatLng(viewport.limit.south, 85.30)),
      closeTo(3000, 40),
    );
    expect(
      distance(const LatLng(27.71, 85.34), LatLng(27.71, viewport.limit.east)),
      closeTo(3000, 40),
    );
  });

  test('keeps a single point inside a bounded area', () {
    final viewport = RideMapViewport.around(points: const [LatLng(27.7, 85.3)]);

    expect(viewport.limit.contains(const LatLng(27.72, 85.3)), isTrue);
    expect(viewport.limit.contains(const LatLng(27.8, 85.3)), isFalse);
  });

  test('stops zooming out once the limit fits the map', () {
    final viewport = RideMapViewport.around(points: const [LatLng(27.7, 85.3)]);

    final phone = viewport.minZoom(width: 360, height: 320);
    final tablet = viewport.minZoom(width: 720, height: 640);

    expect(phone, inInclusiveRange(11, 14));
    expect(tablet, greaterThan(phone));
    expect(
      viewport.minZoom(width: double.infinity, height: 320),
      RideMapViewport.floorZoom,
    );
  });
}
