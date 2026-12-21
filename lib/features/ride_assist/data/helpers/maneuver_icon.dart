import 'dart:math' as math;

import '../../../../core/services/vehicle/domain/enums/maneuver.dart';

abstract final class ManeuverIcon {
  static const int gridSize = 24;
  static const double minScore = 0.85;
  static const List<String> _sides = ['left', 'right'];
  static final RegExp _suffix = RegExp(
    r'(_(\d+(dp|px)?|black|white|dark|light|night|day|vd|v\d+|rtl|ltr|filled|outline))+$',
  );

  static List<String> get mapsDrawables => [
    for (final name in [
      'depart',
      'destination',
      'destination_left',
      'destination_right',
      'destination_straight',
      'fork_left',
      'fork_right',
      'keep_left',
      'keep_right',
      'merge',
      'merge_left',
      'merge_right',
      'name_change',
      'straight',
      'u_turn_left',
      'u_turn_right',
      'roundabout_enter_ccw',
      'roundabout_enter_cw',
      'roundabout_exit_ccw',
      'roundabout_exit_cw',
      for (final kind in ['normal', 'sharp', 'slight'])
        for (final side in _sides) 'turn_${kind}_$side',
      for (final ramp in ['on_ramp', 'off_ramp'])
        for (final kind in ['keep', 'normal', 'sharp', 'slight', 'u_turn'])
          for (final side in _sides) '${ramp}_${kind}_$side',
      for (final dir in ['ccw', 'cw']) ...[
        'roundabout_enter_and_exit_$dir',
        'roundabout_enter_and_exit_${dir}_straight',
        'roundabout_enter_and_exit_${dir}_u_turn',
        for (final kind in ['normal', 'sharp', 'slight'])
          for (final side in _sides)
            'roundabout_enter_and_exit_${dir}_${kind}_$side',
      ],
    ])
      'maneuver_$name',
  ];

  static String? canonicalName({required String entry}) {
    const prefix = 'maneuver_';
    final at = entry.indexOf(prefix);
    if (at < 0) {
      return null;
    }
    final name = entry.substring(at).replaceAll(_suffix, '');
    return name.length > prefix.length ? name : null;
  }

  static Maneuver? maneuverOf({required String? entry}) {
    if (entry == null) {
      return null;
    }
    final name = canonicalName(entry: entry);
    return name == null ? null : Maneuver.fromDrawable(name: name);
  }

  static List<double>? grid({
    required List<int> argb,
    required int width,
    required int height,
  }) {
    if (width <= 0 || height <= 0 || argb.length < width * height) {
      return null;
    }
    int channel(int pixel, int shift) => (pixel & 0xFFFFFFFF) >> shift & 0xFF;
    final background = argb[0];
    final transparent = channel(background, 24) < 128;
    final ink = [
      for (var i = 0; i < width * height; i++)
        transparent
            ? channel(argb[i], 24) / 255
            : [16, 8, 0]
                      .map(
                        (shift) =>
                            (channel(argb[i], shift) -
                                    channel(background, shift))
                                .abs(),
                      )
                      .reduce(math.max) /
                  255,
    ];
    var x0 = width;
    var y0 = height;
    var x1 = -1;
    var y1 = -1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (ink[y * width + x] > 0.2) {
          x0 = math.min(x0, x);
          x1 = math.max(x1, x);
          y0 = math.min(y0, y);
          y1 = math.max(y1, y);
        }
      }
    }
    if (x1 < 0) {
      return null;
    }
    final side = math.max(x1 - x0 + 1, y1 - y0 + 1).toDouble();
    final sx = (x0 + x1 + 1) / 2 - side / 2;
    final sy = (y0 + y1 + 1) / 2 - side / 2;
    final cell = side / gridSize;
    final out = List<double>.filled(gridSize * gridSize, 0);
    for (var gy = 0; gy < gridSize; gy++) {
      for (var gx = 0; gx < gridSize; gx++) {
        final ax = (sx + gx * cell).floor();
        final bx = (sx + (gx + 1) * cell).ceil();
        final ay = (sy + gy * cell).floor();
        final by = (sy + (gy + 1) * cell).ceil();
        var sum = 0.0;
        for (var y = ay; y < by; y++) {
          for (var x = ax; x < bx; x++) {
            if (x >= 0 && x < width && y >= 0 && y < height) {
              sum += ink[y * width + x];
            }
          }
        }
        out[gy * gridSize + gx] = sum / math.max(1, (bx - ax) * (by - ay));
      }
    }
    return out;
  }

  static double similarity({required List<double> a, required List<double> b}) {
    var dot = 0.0;
    var na = 0.0;
    var nb = 0.0;
    for (var i = 0; i < a.length; i++) {
      dot += a[i] * b[i];
      na += a[i] * a[i];
      nb += b[i] * b[i];
    }
    return na == 0 || nb == 0 ? 0 : dot / math.sqrt(na * nb);
  }

  static ({String name, Maneuver maneuver, double score})? match({
    required List<double> icon,
    required Map<String, List<double>> templates,
  }) {
    ({String name, Maneuver maneuver, double score})? best;
    for (final template in templates.entries) {
      final score = similarity(a: icon, b: template.value);
      if (best == null || score > best.score) {
        best = (
          name: template.key,
          maneuver: Maneuver.fromDrawable(name: template.key),
          score: score,
        );
      }
    }
    return best != null && best.score >= minScore ? best : null;
  }
}
