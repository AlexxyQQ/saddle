import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/physics.dart';

@immutable
class SaddleSpring {
  const SaddleSpring({required this.dampingRatio, required this.response});

  static const SaddleSpring smooth = SaddleSpring(
    dampingRatio: 1,
    response: 0.35,
  );
  static const SaddleSpring snappy = SaddleSpring(
    dampingRatio: 1,
    response: 0.25,
  );
  static const SaddleSpring gentle = SaddleSpring(
    dampingRatio: 1,
    response: 0.5,
  );
  static const SaddleSpring bouncy = SaddleSpring(
    dampingRatio: 0.75,
    response: 0.4,
  );
  static const SaddleSpring sheet = SaddleSpring(
    dampingRatio: 0.8,
    response: 0.3,
  );
  static const SaddleSpring move = SaddleSpring(dampingRatio: 1, response: 0.4);

  static const Tolerance tolerance = Tolerance(velocity: 0.01);

  final double dampingRatio;
  final double response;

  SpringDescription get description {
    final omega = 2 * math.pi / response;
    return SpringDescription(
      mass: 1,
      stiffness: omega * omega,
      damping: 2 * dampingRatio * omega,
    );
  }

  SpringSimulation simulate({
    required double from,
    required double to,
    double velocity = 0,
  }) => SpringSimulation(description, from, to, velocity, tolerance: tolerance);

  @override
  bool operator ==(Object other) =>
      other is SaddleSpring &&
      other.dampingRatio == dampingRatio &&
      other.response == response;

  @override
  int get hashCode => Object.hash(dampingRatio, response);
}
