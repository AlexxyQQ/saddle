import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';

class SaddleCard extends StatelessWidget {
  const SaddleCard({
    required this.child,
    super.key,
    this.onTap,
    this.tone = SaddleTone.neutral,
    this.padding = SaddleSpacing.cardInsets,
    this.semanticLabel,
  }) : _glass = false;

  const SaddleCard.glass({
    required this.child,
    super.key,
    this.onTap,
    this.padding = SaddleSpacing.cardInsets,
    this.semanticLabel,
  }) : tone = SaddleTone.neutral,
       _glass = true;

  final Widget child;
  final VoidCallback? onTap;
  final SaddleTone tone;
  final EdgeInsetsGeometry padding;
  final String? semanticLabel;
  final bool _glass;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final padded = Padding(padding: padding, child: child);

    Widget card;
    if (_glass) {
      final shape = SaddleRadii.shape(
        SaddleRadii.lg,
        side: BorderSide(color: c.glassBorder),
      );
      final fill = c.glassFill.withValues(alpha: math.max(c.glassFill.a, 0.82));
      card = ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: m.blurRegular,
            sigmaY: m.blurRegular,
          ),
          child: DecoratedBox(
            decoration: ShapeDecoration(color: fill, shape: shape),
            child: Stack(
              children: [
                padded,
                Positioned(
                  top: 0,
                  left: SaddleRadii.lg,
                  right: SaddleRadii.lg,
                  height: 1,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            c.glassBorder.withValues(alpha: 0),
                            c.glassBorder.withValues(
                              alpha: math.min(1, c.glassBorder.a * 2.5),
                            ),
                            c.glassBorder.withValues(alpha: 0),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } else {
      final neutral = tone == SaddleTone.neutral;
      final fg = tone.foreground(c);
      final shape = SaddleRadii.shape(
        SaddleRadii.lg,
        side: BorderSide(color: neutral ? c.stroke : fg.withValues(alpha: 0.4)),
      );
      card = DecoratedBox(
        decoration: ShapeDecoration(
          color: neutral
              ? c.surface
              : Color.alphaBlend(tone.soft(c), c.surface),
          shape: shape,
          shadows: m.shadowLow,
        ),
        child: padded,
      );
    }

    if (onTap == null) {
      return card;
    }
    return Pressable(
      onTap: onTap,
      pressedScale: 0.98,
      semanticLabel: semanticLabel,
      focusBorderRadius: SaddleRadii.lgAll,
      child: card,
    );
  }
}
