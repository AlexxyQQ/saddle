import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'saddle_page_transitions.dart';

class SaddlePageDimmed extends StatelessWidget {
  const SaddlePageDimmed({
    required this.secondaryAnimation,
    required this.scrim,
    required this.child,
    super.key,
  });

  final Animation<double> secondaryAnimation;
  final Color scrim;
  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.passthrough,
    children: [
      child,
      Positioned.fill(
        child: IgnorePointer(
          child: AnimatedBuilder(
            animation: secondaryAnimation,
            builder: (context, _) => secondaryAnimation.value == 0
                ? const SizedBox.shrink()
                : ColoredBox(
                    color: scrim.withValues(
                      alpha:
                          SaddlePageTransitionsBuilder.dimAlpha *
                          secondaryAnimation.value,
                    ),
                  ),
          ),
        ),
      ),
    ],
  );
}
