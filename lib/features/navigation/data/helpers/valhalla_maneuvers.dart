import '../../../../core/services/vehicle/domain/enums/maneuver.dart';

abstract final class ValhallaManeuvers {
  static const int roundaboutEnter = 26;
  static const double straightBelow = 25;
  static const double slightBelow = 70;
  static const double normalBelow = 120;

  static Maneuver map({required int type, double? roundaboutTurn}) =>
      switch (type) {
        4 || 5 || 6 => Maneuver.destination,
        9 => Maneuver.slightRight,
        10 => Maneuver.right,
        11 => Maneuver.sharpRight,
        12 || 13 => Maneuver.uTurn,
        14 => Maneuver.sharpLeft,
        15 => Maneuver.left,
        16 => Maneuver.slightLeft,
        18 || 20 || 23 || 37 => Maneuver.forkRight,
        19 || 21 || 24 || 38 => Maneuver.forkLeft,
        roundaboutEnter => roundabout(turn: roundaboutTurn),
        _ => Maneuver.straight,
      };

  static Maneuver roundabout({required double? turn}) {
    if (turn == null || turn.abs() < straightBelow) {
      return Maneuver.roundabout;
    }
    final right = turn > 0;
    final size = turn.abs();
    if (size < slightBelow) {
      return right
          ? Maneuver.roundaboutSlightRight
          : Maneuver.roundaboutSlightLeft;
    }
    if (size < normalBelow) {
      return right ? Maneuver.roundaboutRight : Maneuver.roundaboutLeft;
    }
    return right ? Maneuver.roundaboutSharpRight : Maneuver.roundaboutSharpLeft;
  }
}
