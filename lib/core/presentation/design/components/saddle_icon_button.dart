import 'dart:ui';

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';
import 'enums/saddle_icon_button_variant.dart';

export 'enums/saddle_icon_button_variant.dart';

class SaddleIconButton extends StatelessWidget {
  const SaddleIconButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    super.key,
    this.variant = SaddleIconButtonVariant.tonal,
    this.round = true,
    this.iconColor,
  });

  final IconData icon;
  final VoidCallback? onPressed;

  final String semanticLabel;
  final SaddleIconButtonVariant variant;

  final bool round;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final enabled = onPressed != null;
    final shape = round
        ? SaddleRadii.pillShape(
            side: variant == SaddleIconButtonVariant.glass
                ? BorderSide(color: c.glassBorder)
                : BorderSide.none,
          )
        : SaddleRadii.shape(
            SaddleRadii.sm,
            side: variant == SaddleIconButtonVariant.glass
                ? BorderSide(color: c.glassBorder)
                : BorderSide.none,
          );
    final fill = switch (variant) {
      SaddleIconButtonVariant.tonal => c.surfaceRaised,
      SaddleIconButtonVariant.glass => c.glassFill,
      SaddleIconButtonVariant.plain => const Color(0x00000000),
    };
    Widget visual = DecoratedBox(
      decoration: ShapeDecoration(color: fill, shape: shape),
      child: SizedBox.square(
        dimension: 40,
        child: Icon(icon, size: 22, color: iconColor ?? c.ink),
      ),
    );
    if (variant == SaddleIconButtonVariant.glass) {
      visual = ClipPath(
        clipper: ShapeBorderClipper(shape: shape),
        child: BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: m.blurRegular,
            sigmaY: m.blurRegular,
          ),
          child: visual,
        ),
      );
    }
    return Tooltip(
      message: semanticLabel,
      excludeFromSemantics: true,
      child: AnimatedOpacity(
        opacity: enabled ? 1 : 0.4,
        duration: SaddleMotion.duration(context, SaddleMotion.quick),
        child: Pressable(
          onTap: onPressed,
          semanticLabel: semanticLabel,
          focusBorderRadius: SaddleRadii.pillAll,
          child: SizedBox.square(
            dimension: SaddleSpacing.minTouchTarget,
            child: Center(child: visual),
          ),
        ),
      ),
    );
  }
}
