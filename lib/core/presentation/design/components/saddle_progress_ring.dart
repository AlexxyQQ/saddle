import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';
import 'saddle_progress_ring_painter.dart';

class SaddleProgressRing extends StatelessWidget {
  const SaddleProgressRing({
    required this.value,
    super.key,
    this.size = 64,
    this.strokeWidth = 8,
    this.tone = SaddleTone.accent,
    this.child,
    this.semanticLabel,
  });

  final double value;
  final double size;
  final double strokeWidth;
  final SaddleTone tone;
  final Widget? child;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final target = value.clamp(0.0, 1.0);
    final color = tone == SaddleTone.neutral
        ? c.inkSecondary
        : tone.foreground(c);
    return Semantics(
      label: semanticLabel,
      value: '${(target * 100).round()}%',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            ExcludeSemantics(
              child: RepaintBoundary(
                child: SpringBuilder(
                  value: target,
                  builder: (context, v, _) => CustomPaint(
                    size: Size.square(size),
                    painter: SaddleProgressRingPainter(
                      progress: v.clamp(0.0, 1.0),
                      strokeWidth: strokeWidth,
                      trackColor: c.strokeStrong,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
            ?child,
          ],
        ),
      ),
    );
  }
}
