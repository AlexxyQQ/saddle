import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';

void main() {
  group('fromInstruction', () {
    Maneuver of(String value) => Maneuver.fromInstruction(instruction: value);

    test('keywords', () {
      expect(of('Slight left toward NH 48'), Maneuver.slightLeft);
      expect(of('At the roundabout, take the 2nd exit'), Maneuver.roundabout);
      expect(of('Keep right at the fork'), Maneuver.forkRight);
      expect(of('Continue onto Ring Rd'), Maneuver.straight);
      expect(of('Bear right onto NH 48'), Maneuver.slightRight);
      expect(of('Take the ramp on the left'), Maneuver.forkLeft);
      expect(of('Make a U-turn'), Maneuver.uTurn);
      expect(of('Arrive at destination'), Maneuver.destination);
      expect(of('Sharp right'), Maneuver.sharpRight);
      expect(of('Turn left'), Maneuver.left);
      expect(of('Turn right'), Maneuver.right);
    });
  });

  group('fromDrawable', () {
    Maneuver of(String value) => Maneuver.fromDrawable(name: value);

    test('Maps drawable names', () {
      expect(of('maneuver_turn_sharp_left'), Maneuver.sharpLeft);
      expect(of('maneuver_on_ramp_keep_right'), Maneuver.forkRight);
      expect(of('maneuver_off_ramp_u_turn_left'), Maneuver.uTurn);
      expect(
        of('maneuver_roundabout_enter_and_exit_cw_slight_left'),
        Maneuver.roundaboutSlightLeft,
      );
      expect(
        of('maneuver_roundabout_enter_and_exit_cw_normal_right'),
        Maneuver.roundaboutRight,
      );
      expect(
        of('maneuver_roundabout_enter_and_exit_cw_u_turn'),
        Maneuver.roundaboutSharpRight,
      );
      expect(
        of('maneuver_roundabout_enter_and_exit_cw_straight'),
        Maneuver.roundabout,
      );
      expect(of('maneuver_roundabout_exit_cw'), Maneuver.roundabout);
      expect(of('maneuver_destination_right'), Maneuver.destination);
      expect(of('maneuver_merge_left'), Maneuver.straight);
    });
  });

  test('sides and roundabouts', () {
    expect(Maneuver.sharpLeft.towardsLeft, isTrue);
    expect(Maneuver.right.towardsRight, isTrue);
    expect(Maneuver.uTurn.towardsLeft || Maneuver.uTurn.towardsRight, isFalse);
    expect(Maneuver.values.where((m) => m.isRoundabout), hasLength(7));
  });

  test('tryParse', () {
    expect(Maneuver.tryParse(name: 'forkLeft'), Maneuver.forkLeft);
    expect(Maneuver.tryParse(name: 'nope'), isNull);
    expect(Maneuver.tryParse(name: null), isNull);
  });
}
