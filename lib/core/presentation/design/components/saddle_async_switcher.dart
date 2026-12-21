import 'package:flutter/material.dart';

import '../motion/saddle_motion.dart';

class SaddleAsyncSwitcher extends StatelessWidget {
  const SaddleAsyncSwitcher({
    required this.stateKey,
    required this.child,
    super.key,
    this.alignment = Alignment.topCenter,
  });

  final Object stateKey;
  final Widget child;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final reduced = SaddleMotion.reduced(context);
    final duration = reduced
        ? SaddleMotion.quick
        : const Duration(milliseconds: 320);
    final switcher = AnimatedSwitcher(
      duration: duration,
      reverseDuration: const Duration(milliseconds: 160),
      switchInCurve: SaddleMotion.emphasizedCurve,
      switchOutCurve: SaddleMotion.exitCurve,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: reduced
            ? child
            : ScaleTransition(
                scale: Tween<double>(begin: 0.98, end: 1).animate(animation),
                alignment: Alignment.topCenter,
                child: child,
              ),
      ),
      layoutBuilder: (current, previous) => Stack(
        alignment: alignment,
        clipBehavior: Clip.none,
        children: [
          for (final old in previous)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: IgnorePointer(child: old),
            ),
          ?current,
        ],
      ),
      child: KeyedSubtree(key: ValueKey<Object>(stateKey), child: child),
    );
    if (reduced) {
      return switcher;
    }
    return AnimatedSize(
      duration: duration,
      curve: SaddleMotion.emphasizedCurve,
      alignment: Alignment.topCenter,
      child: switcher,
    );
  }
}
