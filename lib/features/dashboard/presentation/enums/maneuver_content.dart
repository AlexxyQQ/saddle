import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/services/vehicle/domain/enums/maneuver.dart';

extension ManeuverContent on Maneuver {
  IconData get icon => switch (this) {
    Maneuver.left => Icons.turn_left,
    Maneuver.sharpLeft => Icons.turn_sharp_left,
    Maneuver.slightLeft => Icons.turn_slight_left,
    Maneuver.right => Icons.turn_right,
    Maneuver.sharpRight => Icons.turn_sharp_right,
    Maneuver.slightRight => Icons.turn_slight_right,
    Maneuver.uTurn => Icons.u_turn_left,
    Maneuver.straight => Icons.straight,
    Maneuver.destination => Icons.sports_score,
    Maneuver.forkLeft => Icons.fork_left,
    Maneuver.forkRight => Icons.fork_right,
    Maneuver.roundabout ||
    Maneuver.roundaboutSlightRight ||
    Maneuver.roundaboutRight ||
    Maneuver.roundaboutSharpRight => Icons.roundabout_right,
    Maneuver.roundaboutSharpLeft ||
    Maneuver.roundaboutLeft ||
    Maneuver.roundaboutSlightLeft => Icons.roundabout_left,
  };

  String get titleKey => 'features.dashboard.navigation.maneuvers.$name';

  String get title => titleKey.tr();
}
