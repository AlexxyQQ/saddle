import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'saddle_motion.dart';
import 'saddle_page_dimmed.dart';

class SaddlePageTransitionsBuilder extends PageTransitionsBuilder {
  const SaddlePageTransitionsBuilder();

  static const CupertinoPageTransitionsBuilder _cupertino =
      CupertinoPageTransitionsBuilder();
  static const double _parallax = 0.3;
  static const double dimAlpha = 0.08;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (SaddleMotion.reduced(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final platform = Theme.of(context).platform;
    final scrim = Theme.of(context).colorScheme.scrim;
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      final page = _cupertino.buildTransitions<T>(
        route,
        context,
        animation,
        secondaryAnimation,
        child,
      );
      return SaddlePageDimmed(
        secondaryAnimation: secondaryAnimation,
        scrim: scrim,
        child: page,
      );
    }
    final enter = Tween<Offset>(
      begin: const Offset(1, 0),
      end: Offset.zero,
    ).chain(CurveTween(curve: SaddleMotion.emphasizedCurve));
    final exit = Tween<Offset>(
      begin: Offset.zero,
      end: const Offset(-_parallax, 0),
    ).chain(CurveTween(curve: SaddleMotion.emphasizedCurve));
    return SaddlePageDimmed(
      secondaryAnimation: secondaryAnimation,
      scrim: scrim,
      child: SlideTransition(
        position: secondaryAnimation.drive(exit),
        child: SlideTransition(
          position: animation.drive(enter),
          child: DecoratedBox(
            decoration: BoxDecoration(
              boxShadow: [
                BoxShadow(color: scrim.withValues(alpha: 0.18), blurRadius: 16),
              ],
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
