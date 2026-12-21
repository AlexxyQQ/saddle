import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/ride_assist/data/helpers/maneuver_icon.dart';

void main() {
  const black = 0xFF000000;
  const white = 0xFFFFFFFF;
  const green = 0xFF00654F;

  List<int> arrow({
    required int size,
    required bool right,
    required int ink,
    required int background,
    int pad = 0,
  }) {
    final s = size - 2 * pad;
    final px = List<int>.filled(size * size, background);
    void fill(double x0, double y0, double x1, double y1) {
      final ya = (pad + y0 * s / 24).toInt();
      final yb = (pad + y1 * s / 24).toInt();
      final xa = (pad + x0 * s / 24).toInt();
      final xb = (pad + x1 * s / 24).toInt();
      for (var y = ya; y < yb; y++) {
        for (var x = xa; x < xb; x++) {
          px[y * size + (right ? x : size - 1 - x)] = ink;
        }
      }
    }

    fill(3, 9, 6, 22);
    fill(3, 9, 18, 12);
    fill(15, 5, 18, 16);
    fill(18, 8, 21, 13);
    return px;
  }

  List<double> grid(List<int> px, int size) =>
      ManeuverIcon.grid(argb: px, width: size, height: size)!;

  final templates = {
    'maneuver_turn_normal_right': grid(
      arrow(size: 96, right: true, ink: black, background: 0),
      96,
    ),
    'maneuver_turn_normal_left': grid(
      arrow(size: 96, right: false, ink: black, background: 0),
      96,
    ),
  };

  test('matches across size, padding and colour', () {
    final right = ManeuverIcon.match(
      icon: grid(
        arrow(size: 138, right: true, ink: white, background: 0, pad: 20),
        138,
      ),
      templates: templates,
    )!;
    expect(right.maneuver, Maneuver.right);
    final left = ManeuverIcon.match(
      icon: grid(
        arrow(size: 48, right: false, ink: white, background: green),
        48,
      ),
      templates: templates,
    )!;
    expect(left.maneuver, Maneuver.left);
  });

  test('a blank or unknown shape is not matched', () {
    expect(
      ManeuverIcon.grid(argb: List.filled(64 * 64, 0), width: 64, height: 64),
      isNull,
    );
    final disc = [
      for (var i = 0; i < 64 * 64; i++)
        (i % 64 - 32) * (i % 64 - 32) + (i ~/ 64 - 32) * (i ~/ 64 - 32) < 400
            ? white
            : 0,
    ];
    expect(
      ManeuverIcon.match(icon: grid(disc, 64), templates: templates),
      isNull,
    );
  });

  test('Maps drawable names', () {
    expect(ManeuverIcon.mapsDrawables, hasLength(64));
    expect(ManeuverIcon.mapsDrawables.toSet(), hasLength(64));
    expect(
      ManeuverIcon.maneuverOf(entry: 'maneuver_turn_sharp_left'),
      Maneuver.sharpLeft,
    );
    expect(ManeuverIcon.maneuverOf(entry: null), isNull);
  });

  test('canonical name reads renamed drawables', () {
    expect(
      ManeuverIcon.canonicalName(
        entry: 'ic_maneuver_turn_normal_left_24_white',
      ),
      'maneuver_turn_normal_left',
    );
    expect(
      ManeuverIcon.canonicalName(
        entry: 'maneuver_roundabout_enter_and_exit_cw_u_turn',
      ),
      'maneuver_roundabout_enter_and_exit_cw_u_turn',
    );
    expect(
      ManeuverIcon.maneuverOf(entry: 'nav_maneuver_turn_sharp_right_vd'),
      Maneuver.sharpRight,
    );
    expect(ManeuverIcon.canonicalName(entry: 'ic_turn_on_location'), isNull);
    expect(ManeuverIcon.canonicalName(entry: 'maneuver_'), isNull);
  });
}
