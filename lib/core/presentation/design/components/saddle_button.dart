import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';
import 'enums/saddle_button_size.dart';
import 'enums/saddle_button_variant.dart';

export 'enums/saddle_button_size.dart';
export 'enums/saddle_button_variant.dart';

class SaddleButton extends StatelessWidget {
  const SaddleButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.variant = SaddleButtonVariant.primary,
    this.size = SaddleButtonSize.regular,
    this.icon,
    this.loading = false,
    this.expand = false,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onPressed;
  final SaddleButtonVariant variant;
  final SaddleButtonSize size;
  final IconData? icon;

  final bool loading;

  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final m = SaddleMaterials.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final enabled = onPressed != null;
    final compact = size == SaddleButtonSize.compact;

    final (Color bg, Color fg, Color? stroke) = switch (variant) {
      SaddleButtonVariant.primary => (c.accent, c.onAccent, null),
      SaddleButtonVariant.secondary => (
        const Color(0x00000000),
        c.ink,
        c.strokeStrong,
      ),
      SaddleButtonVariant.tonal => (c.accentSoft, c.accent, null),
      SaddleButtonVariant.ghost => (const Color(0x00000000), c.accent, null),
      SaddleButtonVariant.danger => (c.danger, c.onDanger, null),
    };
    final glow = variant == SaddleButtonVariant.primary && dark && enabled;

    final style = (compact ? t.callout : t.bodyStrong).copyWith(
      color: fg,
      fontWeight: FontWeight.w600,
    );
    final iconSize = compact ? 18.0 : 20.0;

    final labelRow = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: SaddleSpacing.sm),
        ],
        Flexible(
          child: Text(
            label,
            style: style,
            maxLines: 2,
            textAlign: TextAlign.center,
          ),
        ),
      ],
    );

    final visualHeight = compact ? 44.0 : 52.0;
    final visual = ConstrainedBox(
      constraints: BoxConstraints(
        minHeight: visualHeight,
        minWidth: expand ? double.infinity : 0,
      ),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: bg,
          shape: SaddleRadii.pillShape(
            side: stroke == null ? BorderSide.none : BorderSide(color: stroke),
          ),
          shadows: glow ? m.accentGlow : null,
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? SaddleSpacing.lg : SaddleSpacing.xxl,
            vertical: SaddleSpacing.sm,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              AnimatedOpacity(
                opacity: loading ? 0 : 1,
                duration: SaddleMotion.duration(context, SaddleMotion.quick),
                child: labelRow,
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: loading ? 1 : 0,
                    duration: SaddleMotion.duration(
                      context,
                      SaddleMotion.quick,
                    ),
                    child: Center(
                      child: loading
                          ? SizedBox.square(
                              dimension: iconSize,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: fg,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return AnimatedOpacity(
      opacity: enabled ? 1 : 0.4,
      duration: SaddleMotion.duration(context, SaddleMotion.quick),
      child: Pressable(
        onTap: enabled && !loading ? onPressed : null,
        haptic: variant == SaddleButtonVariant.primary
            ? SaddleHaptic.light
            : null,
        semanticLabel: semanticLabel,
        focusBorderRadius: SaddleRadii.pillAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: SaddleSpacing.minTouchTarget,
          ),
          child: Center(
            widthFactor: expand ? null : 1,
            heightFactor: 1,
            child: visual,
          ),
        ),
      ),
    );
  }
}
