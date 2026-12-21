import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';

class SaddleSection extends StatelessWidget {
  const SaddleSection({
    required this.title,
    required this.child,
    super.key,
    this.overline,
    this.actionLabel,
    this.onAction,
    this.prominent = false,
    this.bottomGap = SaddleSpacing.sectionGap,
  });

  final String title;
  final Widget child;

  final String? overline;
  final String? actionLabel;
  final VoidCallback? onAction;

  final bool prominent;

  final double bottomGap;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final action = actionLabel;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomGap),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (overline != null)
            Padding(
              padding: const EdgeInsets.only(bottom: SaddleSpacing.xs),
              child: Text(
                overline!.toUpperCase(),
                style: t.overline.copyWith(color: c.inkTertiary),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: (prominent ? t.title2 : t.headline).copyWith(
                      color: c.ink,
                    ),
                  ),
                ),
              ),
              if (action != null)
                Pressable(
                  onTap: onAction,
                  pressedOpacity: 0.6,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: SaddleSpacing.minTouchTarget,
                      minWidth: SaddleSpacing.minTouchTarget,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: Text(
                        action,
                        style: t.callout.copyWith(
                          color: c.accent,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: SaddleSpacing.md),
          child,
        ],
      ),
    );
  }
}
