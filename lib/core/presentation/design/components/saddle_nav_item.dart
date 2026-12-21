import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/pressable.dart';
import '../motion/saddle_motion.dart';
import '../motion/saddle_springs.dart';
import '../motion/spring_controller.dart';
import '../tokens/tokens.dart';
import 'saddle_nav_destination.dart';

class SaddleNavItem extends StatefulWidget {
  const SaddleNavItem({
    required this.destination,
    required this.index,
    required this.selected,
    required this.position,
    required this.rail,
    required this.onTap,
    super.key,
  });

  final SaddleNavDestination destination;
  final int index;
  final bool selected;
  final Animation<double> position;
  final bool rail;
  final VoidCallback onTap;

  @override
  State<SaddleNavItem> createState() => _SaddleNavItemState();
}

class _SaddleNavItemState extends State<SaddleNavItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pop = AnimationController.unbounded(
    vsync: this,
  );

  @override
  void didUpdateWidget(SaddleNavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selected &&
        !oldWidget.selected &&
        !SaddleMotion.reduced(context)) {
      _pop.value = 0;
      unawaited(_pop.springTo(0, spring: SaddleSpring.snappy, velocity: 8));
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final d = widget.destination;
    return Semantics(
      key: Key(d.id),
      identifier: d.id,
      selected: widget.selected,
      button: true,
      label: d.label,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Pressable(
        pressedScale: 0.92,
        haptic: widget.selected ? null : SaddleHaptic.selection,
        onTap: widget.onTap,
        focusBorderRadius: SaddleRadii.pillAll,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minWidth: SaddleSpacing.minTouchTarget,
            minHeight: SaddleSpacing.minTouchTarget,
          ),
          child: AnimatedBuilder(
            animation: Listenable.merge([widget.position, _pop]),
            builder: (context, _) {
              final sel = (1 - (widget.position.value - widget.index).abs())
                  .clamp(0.0, 1.0);
              final color = Color.lerp(c.inkSecondary, c.accent, sel)!;
              final scale = 1 + 0.12 * _pop.value;
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Transform.scale(
                    scale: scale,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(
                          opacity: 1 - sel,
                          child: Icon(d.icon, size: 24, color: color),
                        ),
                        Opacity(
                          opacity: sel,
                          child: Icon(d.selectedIcon, size: 24, color: color),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: SaddleSpacing.xxs),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Opacity(
                          opacity: 1 - sel,
                          child: Text(
                            d.label,
                            maxLines: 1,
                            style: t.caption.copyWith(
                              color: color,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Opacity(
                          opacity: sel,
                          child: Text(
                            d.label,
                            maxLines: 1,
                            style: t.caption.copyWith(
                              color: color,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
