import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../motion/saddle_motion.dart';
import '../motion/saddle_springs.dart';

class SaddleDialogTransition extends StatelessWidget {
  const SaddleDialogTransition({
    required this.animation,
    required this.child,
    super.key,
  });

  static const SaddleSpring _spring = SaddleSpring.smooth;
  static final SpringSimulation _enterSim = _spring.simulate(from: 0, to: 1);

  final Animation<double> animation;
  final Widget child;

  double _enter(double t) {
    if (t >= 1) {
      return 1;
    }
    return _enterSim.x(t * 0.45);
  }

  @override
  Widget build(BuildContext context) {
    final reduced = SaddleMotion.reduced(context);
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final t = animation.value;
        final reversing = animation.status == AnimationStatus.reverse;
        final progress = reversing ? Curves.easeIn.transform(t) : _enter(t);
        final opacity = (reversing ? progress : Curves.easeOut.transform(t))
            .clamp(0.0, 1.0);
        if (reduced) {
          return Opacity(opacity: t.clamp(0.0, 1.0), child: child);
        }
        return Opacity(
          opacity: opacity,
          child: Transform.scale(scale: 0.92 + 0.08 * progress, child: child),
        );
      },
    );
  }
}
