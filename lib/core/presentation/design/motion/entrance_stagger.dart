import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'entrance.dart';

abstract final class EntranceStagger {
  static const Duration maxTotal = Duration(milliseconds: 250);

  static List<Duration> delays({
    required int count,
    Duration firstStep = const Duration(milliseconds: 70),
    double decay = 0.72,
    Duration cap = maxTotal,
  }) {
    final raw = <double>[];
    var total = 0.0;
    for (var i = 0; i < count; i++) {
      if (i > 0) {
        total += firstStep.inMicroseconds * math.pow(decay, i - 1);
      }
      raw.add(total);
    }
    final scale = total > cap.inMicroseconds ? cap.inMicroseconds / total : 1.0;
    return [
      for (final value in raw) Duration(microseconds: (value * scale).round()),
    ];
  }

  static List<Widget> wrap({
    required List<Widget> children,
    Duration baseDelay = Duration.zero,
    Duration firstStep = const Duration(milliseconds: 70),
    double decay = 0.72,
  }) {
    final steps = delays(
      count: children.length,
      firstStep: firstStep,
      decay: decay,
    );
    return [
      for (var i = 0; i < children.length; i++)
        Entrance(
          delay: baseDelay + steps[i],
          weight: math.max(0.5, 1 - 0.12 * i),
          child: children[i],
        ),
    ];
  }
}
