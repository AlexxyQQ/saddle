import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/saddle_motion.dart';
import '../tokens/tokens.dart';

class SaddleStatusBadge extends StatefulWidget {
  const SaddleStatusBadge({
    required this.label,
    super.key,
    this.tone = SaddleTone.neutral,
    this.dot = false,
    this.pulse = false,
    this.icon,
  });

  final String label;
  final SaddleTone tone;

  final bool dot;

  final bool pulse;

  final IconData? icon;

  @override
  State<SaddleStatusBadge> createState() => _SaddleStatusBadgeState();
}

class _SaddleStatusBadgeState extends State<SaddleStatusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(SaddleStatusBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final run = widget.dot && widget.pulse && !SaddleMotion.reduced(context);
    if (run && !_controller.isAnimating) {
      unawaited(_controller.repeat(reverse: true));
    } else if (!run && _controller.isAnimating) {
      _controller
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final fg = widget.tone.foreground(c);
    final textStyle = t.caption.copyWith(
      color: fg,
      fontWeight: FontWeight.w700,
    );
    return Semantics(
      container: true,
      label: widget.label,
      child: ExcludeSemantics(
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: widget.tone.soft(c),
            shape: SaddleRadii.pillShape(),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: SaddleSpacing.md,
              vertical: SaddleSpacing.xs + 1,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (widget.dot) ...[
                  FadeTransition(
                    opacity: Tween<double>(begin: 1, end: 0.35).animate(
                      CurvedAnimation(
                        parent: _controller,
                        curve: Curves.easeInOut,
                      ),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: fg,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: 6),
                    ),
                  ),
                  const SizedBox(width: SaddleSpacing.sm - 2),
                ],
                if (widget.icon != null) ...[
                  Icon(widget.icon, size: 14, color: fg),
                  const SizedBox(width: SaddleSpacing.xs),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    style: textStyle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
