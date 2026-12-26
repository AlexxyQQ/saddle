import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/navigation/data/helpers/valhalla_maneuvers.dart';

void main() {
  test('turns map to their direction and size', () {
    const expected = {
      9: Maneuver.slightRight,
      10: Maneuver.right,
      11: Maneuver.sharpRight,
      12: Maneuver.uTurn,
      13: Maneuver.uTurn,
      14: Maneuver.sharpLeft,
      15: Maneuver.left,
      16: Maneuver.slightLeft,
    };
    for (final entry in expected.entries) {
      expect(ValhallaManeuvers.map(type: entry.key), entry.value);
    }
  });

  test('every kind of destination maps to destination', () {
    for (final type in [4, 5, 6]) {
      expect(ValhallaManeuvers.map(type: type), Maneuver.destination);
    }
  });

  test('ramps, exits and stays keep their side', () {
    for (final type in [18, 20, 23, 37]) {
      expect(ValhallaManeuvers.map(type: type), Maneuver.forkRight);
    }
    for (final type in [19, 21, 24, 38]) {
      expect(ValhallaManeuvers.map(type: type), Maneuver.forkLeft);
    }
  });

  test('starts, continues, merges and ferries go straight', () {
    for (final type in [0, 1, 2, 3, 7, 8, 17, 22, 25, 27, 28, 29]) {
      expect(ValhallaManeuvers.map(type: type), Maneuver.straight);
    }
  });

  group('roundabout exits', () {
    Maneuver exit(double? turn) =>
        ValhallaManeuvers.map(type: 26, roundaboutTurn: turn);

    test('without geometry it is a plain roundabout', () {
      expect(exit(null), Maneuver.roundabout);
    });

    test('an exit ahead stays a plain roundabout', () {
      expect(exit(0), Maneuver.roundabout);
      expect(exit(-24), Maneuver.roundabout);
      expect(exit(24), Maneuver.roundabout);
    });

    test('slight, normal and sharp exits to the right', () {
      expect(exit(40), Maneuver.roundaboutSlightRight);
      expect(exit(90), Maneuver.roundaboutRight);
      expect(exit(150), Maneuver.roundaboutSharpRight);
      expect(exit(180), Maneuver.roundaboutSharpRight);
    });

    test('slight, normal and sharp exits to the left', () {
      expect(exit(-40), Maneuver.roundaboutSlightLeft);
      expect(exit(-90), Maneuver.roundaboutLeft);
      expect(exit(-150), Maneuver.roundaboutSharpLeft);
    });
  });
}
