import 'package:flutter/widgets.dart';

import 'saddle_motion.dart';

abstract final class SaddleTransitions {
  static Widget fadeThrough(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (SaddleMotion.reduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final enterFade = CurvedAnimation(
      parent: animation,
      curve: const Interval(0.3, 1, curve: Curves.easeOut),
    );
    final enterScale = Tween<double>(begin: 0.96, end: 1).animate(
      CurvedAnimation(
        parent: animation,
        curve: const Interval(0.3, 1, curve: SaddleMotion.emphasizedCurve),
      ),
    );
    final exitFade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(
        parent: secondaryAnimation,
        curve: const Interval(0, 0.3, curve: Curves.easeIn),
      ),
    );
    return FadeTransition(
      opacity: exitFade,
      child: FadeTransition(
        opacity: enterFade,
        child: ScaleTransition(scale: enterScale, child: child),
      ),
    );
  }

  static Widget sharedAxisVertical(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (SaddleMotion.reduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: SaddleMotion.emphasizedCurve,
      reverseCurve: SaddleMotion.exitCurve,
    );
    final exitFade = Tween<double>(begin: 1, end: 0).animate(
      CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeIn),
    );
    final exitSlide =
        Tween<Offset>(begin: Offset.zero, end: const Offset(0, -0.04)).animate(
          CurvedAnimation(
            parent: secondaryAnimation,
            curve: SaddleMotion.emphasizedCurve,
          ),
        );
    return SlideTransition(
      position: exitSlide,
      child: FadeTransition(
        opacity: exitFade,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.08),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        ),
      ),
    );
  }

  static Widget scaleFade(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => scaleFadeFrom()(context, animation, secondaryAnimation, child);

  static RouteTransitionsBuilder scaleFadeFrom({
    Alignment alignment = Alignment.center,
  }) => (context, animation, secondaryAnimation, child) {
    if (SaddleMotion.reduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: SaddleMotion.emphasizedCurve,
      reverseCurve: SaddleMotion.exitCurve,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        alignment: alignment,
        scale: Tween<double>(begin: 0.92, end: 1).animate(curved),
        child: child,
      ),
    );
  };
}
