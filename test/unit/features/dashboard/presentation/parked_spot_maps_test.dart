import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/dashboard/domain/entities/parked_spot.dart';
import 'package:saddle/features/dashboard/presentation/helpers/parked_spot_maps.dart';

void main() {
  final spot = ParkedSpot(
    latitude: 27.7172,
    longitude: 85.324,
    parkedAt: DateTime(2026, 12, 5),
  );

  test('Android opens a Google Maps pin at the spot', () {
    final links = ParkedSpotMaps.links(
      spot: spot,
      platform: TargetPlatform.android,
    );
    expect(links, hasLength(1));
    expect(links.single.host, 'www.google.com');
    expect(links.single.path, '/maps/search/');
    expect(links.single.queryParameters, {
      'api': '1',
      'query': '27.7172,85.324',
    });
  });

  test('iOS tries the Google Maps app, then the web', () {
    final links = ParkedSpotMaps.links(
      spot: spot,
      platform: TargetPlatform.iOS,
    );
    expect(links.map((link) => link.scheme), ['comgooglemaps', 'https']);
    expect(links.first.queryParameters['q'], '27.7172,85.324');
  });
}
