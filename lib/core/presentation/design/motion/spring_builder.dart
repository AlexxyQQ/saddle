import 'dart:async';

import 'package:flutter/widgets.dart';

import 'saddle_motion.dart';
import 'saddle_springs.dart';
import 'spring_controller.dart';

typedef SpringWidgetBuilder =
    Widget Function(BuildContext context, double value, Widget? child);

class SpringBuilder extends StatefulWidget {
  const SpringBuilder({
    required this.value,
    required this.builder,
    super.key,
    this.spring = SaddleSpring.smooth,
    this.initialValue,
    this.child,
  });

  final double value;
  final double? initialValue;
  final SaddleSpring spring;
  final SpringWidgetBuilder builder;
  final Widget? child;

  @override
  State<SpringBuilder> createState() => _SpringBuilderState();
}

class _SpringBuilderState extends State<SpringBuilder>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: widget.initialValue ?? widget.value,
    );
    if (_controller.value != widget.value) {
      unawaited(_controller.springTo(widget.value, spring: widget.spring));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (SaddleMotion.reduced(context) && _controller.value != widget.value) {
      _controller.snapTo(widget.value);
    }
  }

  @override
  void didUpdateWidget(SpringBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value == widget.value) {
      return;
    }
    if (SaddleMotion.reduced(context)) {
      _controller.snapTo(widget.value);
    } else {
      unawaited(_controller.springTo(widget.value, spring: widget.spring));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) =>
        widget.builder(context, _controller.value, child),
  );
}
