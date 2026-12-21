import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/motion/motion.dart';

void main() {
  test('maps response and damping ratio to physical parameters', () {
    final d = SaddleSpring.smooth.description;
    const omega = 2 * math.pi / 0.35;
    expect(d.stiffness, closeTo(omega * omega, 1e-9));
    expect(d.damping, closeTo(2 * omega, 1e-9));
    expect(d.mass, 1);
  });

  test('critically damped spring settles without overshoot', () {
    final sim = SaddleSpring.smooth.simulate(from: 0, to: 1);
    var max = 0.0;
    for (var t = 0.0; t < 2; t += 0.01) {
      max = math.max(max, sim.x(t));
    }
    expect(max, lessThanOrEqualTo(1.0001));
    expect(sim.isDone(2), isTrue);
  });
}
