import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/navigation/data/helpers/photon_parser.dart';

void main() {
  Map<String, dynamic> feature({
    Map<String, Object?> properties = const {},
    Object? coordinates = const [85.325, 27.6734],
  }) => {
    'type': 'Feature',
    'properties': properties,
    'geometry': {'type': 'Point', 'coordinates': coordinates},
  };

  test('reads name, detail and coordinates', () {
    final places = PhotonParser.places({
      'features': [
        feature(
          properties: {
            'name': 'Patan Durbar Square',
            'district': 'Lalitpur-16',
            'city': 'Lalitpur',
            'state': 'Bagmati Province',
            'country': 'Nepal',
          },
        ),
      ],
    });
    expect(places, hasLength(1));
    expect(places.single.name, 'Patan Durbar Square');
    expect(
      places.single.detail,
      'Lalitpur-16, Lalitpur, Bagmati Province, Nepal',
    );
    expect(places.single.latitude, 27.6734);
    expect(places.single.longitude, 85.325);
  });

  test('a street without a name uses the street and house number', () {
    final places = PhotonParser.places({
      'features': [
        feature(
          properties: {
            'street': 'Kantipath',
            'housenumber': '12',
            'city': 'KTM',
          },
        ),
      ],
    });
    expect(places.single.name, 'Kantipath 12');
    expect(places.single.detail, 'KTM');
  });

  test('repeated words are shown once', () {
    final places = PhotonParser.places({
      'features': [
        feature(properties: {'name': 'Pokhara', 'city': 'Pokhara'}),
      ],
    });
    expect(places.single.detail, isEmpty);
  });

  test('features without a name or a position are skipped', () {
    final places = PhotonParser.places({
      'features': [
        feature(properties: {'city': 'Nameless'}),
        feature(properties: {'name': 'No point'}, coordinates: const [1]),
        feature(
          properties: {'name': 'Text point'},
          coordinates: const ['a', 'b'],
        ),
        'not a feature',
        feature(properties: {'name': 'Kept'}),
      ],
    });
    expect(places.map((place) => place.name), ['Kept']);
  });

  test('a response without features is empty', () {
    expect(PhotonParser.places(const {}), isEmpty);
    expect(PhotonParser.places(const {'features': 'x'}), isEmpty);
  });
}
