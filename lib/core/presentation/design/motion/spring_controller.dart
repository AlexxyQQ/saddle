import 'package:flutter/animation.dart';

import 'saddle_springs.dart';

extension SpringController on AnimationController {
  TickerFuture springTo(
    double target, {
    SaddleSpring spring = SaddleSpring.smooth,
    double? velocity,
  }) {
    final carried = velocity ?? (isAnimating ? this.velocity : 0.0);
    return animateWith(
      _SettlingSimulation(
        spring.simulate(from: value, to: target, velocity: carried),
        target,
      ),
    );
  }

  void snapTo(double target) {
    value = target;
  }
}

class _SettlingSimulation extends Simulation {
  _SettlingSimulation(this._inner, this._target)
    : super(tolerance: _inner.tolerance);

  final Simulation _inner;
  final double _target;

  @override
  double x(double time) => _inner.isDone(time) ? _target : _inner.x(time);

  @override
  double dx(double time) => _inner.isDone(time) ? 0 : _inner.dx(time);

  @override
  bool isDone(double time) => _inner.isDone(time);
}
