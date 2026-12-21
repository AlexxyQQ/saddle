import 'dart:async';

import 'package:flutter/widgets.dart';

import 'saddle_motion.dart';
import 'shimmer_slide_gradient.dart';

class Shimmer extends StatefulWidget {
  const Shimmer({
    required this.baseColor,
    required this.highlightColor,
    required this.child,
    super.key,
    this.period = const Duration(milliseconds: 1400),
    this.enabled = true,
  });

  final Color baseColor;
  final Color highlightColor;
  final Widget child;
  final Duration period;
  final bool enabled;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.period);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _updateRunning();
  }

  @override
  void didUpdateWidget(Shimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.period != widget.period) {
      _controller.duration = widget.period;
    }
    _updateRunning();
  }

  void _updateRunning() {
    final shouldRun = widget.enabled && !SaddleMotion.reduced(context);
    if (shouldRun && !_controller.isAnimating) {
      unawaited(_controller.repeat());
    } else if (!shouldRun && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.enabled || SaddleMotion.reduced(context)) {
      return ColorFiltered(
        colorFilter: ColorFilter.mode(widget.baseColor, BlendMode.srcATop),
        child: widget.child,
      );
    }
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) => ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            colors: [widget.baseColor, widget.highlightColor, widget.baseColor],
            stops: const [0.35, 0.5, 0.65],
            transform: ShimmerSlideGradient(_controller.value * 1.4 - 0.7),
          ).createShader(bounds),
          child: child,
        ),
      ),
    );
  }
}
