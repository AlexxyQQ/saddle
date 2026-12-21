import 'dart:async';

import 'package:flutter/widgets.dart';

import 'saddle_motion.dart';
import 'saddle_springs.dart';
import 'spring_controller.dart';

class Entrance extends StatefulWidget {
  const Entrance({
    required this.child,
    super.key,
    this.delay = Duration.zero,
    this.weight = 1,
    this.offset = 12,
    this.startScale = 0.98,
    this.spring = SaddleSpring.smooth,
  });

  final Widget child;
  final Duration delay;
  final double weight;
  final double offset;
  final double startScale;
  final SaddleSpring spring;

  @override
  State<Entrance> createState() => _EntranceState();
}

class _EntranceState extends State<Entrance>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _started = false;
  bool _reduced = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = SaddleMotion.reduced(context);
    if (_started) {
      return;
    }
    _started = true;
    if (widget.delay == Duration.zero || _reduced) {
      _play();
    } else {
      _timer = Timer(widget.delay, _play);
    }
  }

  void _play() {
    if (!mounted) {
      return;
    }
    unawaited(_controller.springTo(1, spring: widget.spring));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final v = _controller.value;
      final remaining = 1 - v;
      final w = _reduced ? 0.0 : widget.weight.clamp(0.0, 1.0);
      return Opacity(
        opacity: v.clamp(0.0, 1.0),
        alwaysIncludeSemantics: true,
        child: Transform.translate(
          offset: Offset(0, widget.offset * w * remaining),
          child: Transform.scale(
            scale: 1 - (1 - widget.startScale) * w * remaining,
            child: child,
          ),
        ),
      );
    },
  );
}
