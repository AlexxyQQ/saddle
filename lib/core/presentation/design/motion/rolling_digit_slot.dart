import 'dart:async';

import 'package:flutter/widgets.dart';

import 'saddle_motion.dart';
import 'saddle_springs.dart';
import 'spring_controller.dart';

class RollingDigitSlot extends StatefulWidget {
  const RollingDigitSlot({
    required this.digit,
    required this.increasing,
    required this.style,
    required this.cell,
    required this.spring,
    super.key,
  });

  final int digit;
  final bool increasing;
  final TextStyle style;
  final Size cell;
  final SaddleSpring spring;

  @override
  State<RollingDigitSlot> createState() => _RollingDigitSlotState();
}

class _RollingDigitSlotState extends State<RollingDigitSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late double _target;

  @override
  void initState() {
    super.initState();
    _target = widget.digit.toDouble();
    _controller = AnimationController.unbounded(vsync: this, value: _target);
  }

  @override
  void didUpdateWidget(RollingDigitSlot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.digit == widget.digit) {
      return;
    }
    final from = oldWidget.digit;
    final to = widget.digit;
    final delta = widget.increasing ? (to - from) % 10 : -((from - to) % 10);
    _target += delta;
    if (SaddleMotion.reduced(context)) {
      _controller.snapTo(_target);
    } else {
      unawaited(_controller.springTo(_target, spring: widget.spring));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _glyph(int index) =>
      Text('${((index % 10) + 10) % 10}', style: widget.style, softWrap: false);

  @override
  Widget build(BuildContext context) {
    final h = widget.cell.height;
    return RepaintBoundary(
      child: SizedBox(
        width: widget.cell.width,
        height: h,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              final p = _controller.value;
              final base = p.floor();
              final frac = p - base;
              return Stack(
                children: [
                  Positioned(top: -frac * h, left: 0, child: _glyph(base)),
                  Positioned(
                    top: (1 - frac) * h,
                    left: 0,
                    child: _glyph(base + 1),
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
