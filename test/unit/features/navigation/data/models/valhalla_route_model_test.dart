import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/navigation/data/models/valhalla_route_model.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';

import '../../support/polyline_encoder.dart';

void main() {
  Map<String, dynamic> json({
    required List<GeoPoint> shape,
    required List<Map<String, Object>> maneuvers,
    String? encoded,
  }) => {
    'trip': {
      'status': 0,
      'summary': {'length': 1.5, 'time': 240.4},
      'legs': [
        {
          'shape': encoded ?? PolylineEncoder.encode(points: shape),
          'maneuvers': maneuvers,
        },
      ],
    },
  };

  Map<String, Object> maneuver(int type, int begin, int end) => {
    'type': type,
    'instruction': 'Go.',
    'length': 0.25,
    'time': 30.0,
    'begin_shape_index': begin,
    'end_shape_index': end,
  };

  const loop = [
    GeoPoint(latitude: 27, longitude: 85),
    GeoPoint(latitude: 27.001, longitude: 85),
    GeoPoint(latitude: 27.0012, longitude: 85.0003),
    GeoPoint(latitude: 27.0012, longitude: 85.0006),
  ];

  test('maps the summary, shape and manoeuvres', () {
    final route = ValhallaRouteModel.fromResponse(
      json(
        shape: loop,
        maneuvers: [maneuver(1, 0, 1), maneuver(15, 1, 2), maneuver(4, 3, 3)],
      ),
    ).toEntity();
    expect(route.distanceM, 1500);
    expect(route.durationS, 240);
    expect(route.shape, hasLength(4));
    expect(route.maneuvers.map((m) => m.maneuver), [
      Maneuver.straight,
      Maneuver.left,
      Maneuver.destination,
    ]);
    expect(route.maneuvers[1].beginIndex, 1);
    expect(route.maneuvers[1].lengthM, 250);
    expect(route.maneuvers[1].durationS, 30);
  });

  group('roundabout exit direction from the shape', () {
    Maneuver exitTo(double latitude, double longitude) {
      final route = ValhallaRouteModel.fromResponse(
        json(
          shape: [
            ...loop,
            GeoPoint(latitude: latitude, longitude: longitude),
          ],
          maneuvers: [
            maneuver(26, 1, 3),
            maneuver(27, 3, 4),
            maneuver(4, 4, 4),
          ],
        ),
      ).toEntity();
      return route.maneuvers.first.maneuver;
    }

    test('leaving east after entering north is a right exit', () {
      expect(exitTo(27.0012, 85.0010), Maneuver.roundaboutRight);
    });

    test('leaving west after entering north is a left exit', () {
      expect(exitTo(27.0012, 84.9996), Maneuver.roundaboutLeft);
    });

    test('leaving north again is straight through', () {
      expect(exitTo(27.0022, 85.0006), Maneuver.roundabout);
    });

    test('turning back is a sharp exit', () {
      expect(exitTo(27.0002, 85.0006), Maneuver.roundaboutSharpRight);
    });
  });

  test('a shape that cannot be decoded is a parse error', () {
    final model = ValhallaRouteModel.fromResponse(
      json(shape: loop, maneuvers: const [], encoded: '\u0001'),
    );
    expect(model.toEntity, throwsA(isA<ParseException>()));
  });

  test('a single point is not a route', () {
    final model = ValhallaRouteModel.fromResponse(
      json(shape: [loop.first], maneuvers: const []),
    );
    expect(model.toEntity, throwsA(isA<ParseException>()));
  });

  test('a response without a trip does not parse', () {
    expect(
      () => ValhallaRouteModel.fromResponse(const {'error': 'No route'}),
      throwsA(isA<TypeError>()),
    );
  });
}
