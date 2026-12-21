import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';

class SaddleChip extends StatelessWidget {
  const SaddleChip({
    required this.label,
    required this.selected,
    required this.onSelected,
    super.key,
    this.icon,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final enabled = onSelected != null;
    return Semantics(
      selected: selected,
      child: Opacity(
        opacity: enabled ? 1 : 0.4,
        child: Pressable(
          onTap: enabled ? () => onSelected!(!selected) : null,
          pressedScale: 0.95,
          haptic: SaddleHaptic.light,
          semanticLabel: label,
          focusBorderRadius: SaddleRadii.pillAll,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SaddleSpacing.minTouchTarget,
            ),
            child: Center(
              widthFactor: 1,
              heightFactor: 1,
              child: SpringBuilder(
                value: selected ? 1 : 0,
                spring: SaddleSpring.snappy,
                builder: (context, v, _) {
                  final p = v.clamp(0.0, 1.0);
                  final fg = Color.lerp(c.inkSecondary, c.accent, p)!;
                  return DecoratedBox(
                    decoration: ShapeDecoration(
                      color: Color.lerp(c.surfaceSunken, c.accentSoft, p),
                      shape: SaddleRadii.pillShape(
                        side: BorderSide(
                          color: Color.lerp(c.stroke, c.accent, p)!,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: SaddleSpacing.chipInsets,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (icon != null) ...[
                            Icon(icon, size: 16, color: fg),
                            const SizedBox(width: SaddleSpacing.xs),
                          ],
                          ClipRect(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: p,
                              child: Opacity(
                                opacity: p,
                                child: Transform.scale(
                                  scale: 0.5 + 0.5 * p,
                                  child: Padding(
                                    padding: const EdgeInsetsDirectional.only(
                                      end: SaddleSpacing.xs,
                                    ),
                                    child: Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: fg,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Text(label, style: t.callout.copyWith(color: fg)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
