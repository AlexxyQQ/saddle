import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';

class SaddleProgressBar extends StatelessWidget {
  const SaddleProgressBar({
    required this.value,
    super.key,
    this.tone = SaddleTone.accent,
    this.height = 8,
    this.semanticLabel,
  });

  final double value;
  final SaddleTone tone;
  final double height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final target = value.clamp(0.0, 1.0);
    final fill = tone == SaddleTone.neutral
        ? c.inkSecondary
        : tone.foreground(c);
    return Semantics(
      label: semanticLabel,
      value: '${(target * 100).round()}%',
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: SizedBox(
            height: height,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: c.strokeStrong,
                shape: const StadiumBorder(),
              ),
              child: SpringBuilder(
                value: target,
                builder: (context, v, _) => Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: FractionallySizedBox(
                    widthFactor: v.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        color: fill,
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
