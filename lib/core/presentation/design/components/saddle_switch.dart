import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';

class SaddleSwitch extends StatefulWidget {
  const SaddleSwitch({
    required this.value,
    required this.onChanged,
    super.key,
    this.semanticLabel,
  });

  final bool value;

  final ValueChanged<bool>? onChanged;
  final String? semanticLabel;

  @override
  State<SaddleSwitch> createState() => _SaddleSwitchState();
}

class _SaddleSwitchState extends State<SaddleSwitch>
    with TickerProviderStateMixin {
  static const double _trackW = 51;
  static const double _trackH = 31;
  static const double _pad = 2;
  static const double _thumb = _trackH - _pad * 2;
  static const double _stretch = 6;
  static const double _travel = _trackW - _pad * 2 - _thumb;
  static const double _flickSpeed = 300;

  late final AnimationController _pos;
  late final AnimationController _press;
  bool _dragging = false;

  bool get _enabled => widget.onChanged != null;

  @override
  void initState() {
    super.initState();
    _pos = AnimationController.unbounded(
      vsync: this,
      value: widget.value ? 1 : 0,
    );
    _press = AnimationController.unbounded(vsync: this);
  }

  @override
  void didUpdateWidget(SaddleSwitch oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && _pos.value != (widget.value ? 1.0 : 0.0)) {
      _animatePos(widget.value, SaddleSpring.snappy);
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    _press.dispose();
    super.dispose();
  }

  void _animatePos(bool on, SaddleSpring spring, {double velocity = 0}) {
    final target = on ? 1.0 : 0.0;
    if (SaddleMotion.reduced(context)) {
      _pos.snapTo(target);
    } else {
      unawaited(_pos.springTo(target, spring: spring, velocity: velocity));
    }
  }

  void _setPressed(bool pressed) {
    final target = pressed ? 1.0 : 0.0;
    if (SaddleMotion.reduced(context)) {
      _press.snapTo(target);
    } else {
      unawaited(_press.springTo(target, spring: SaddleSpring.snappy));
    }
  }

  void _toggleTo(bool next) {
    unawaited(Haptics.play(SaddleHaptic.light));
    widget.onChanged?.call(next);
  }

  void _onTap() => _toggleTo(!widget.value);

  void _onDragStart(DragStartDetails d) {
    _dragging = true;
    _pos.stop();
    _setPressed(true);
  }

  void _onDragUpdate(DragUpdateDetails d) {
    final dx = Directionality.of(context) == TextDirection.rtl
        ? -d.delta.dx
        : d.delta.dx;
    _pos.value = (_pos.value + dx / _travel).clamp(0.0, 1.0);
  }

  void _onDragEnd(DragEndDetails d) {
    _dragging = false;
    _setPressed(false);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final v = (rtl ? -1 : 1) * d.velocity.pixelsPerSecond.dx;
    final flick = v.abs() > _flickSpeed;
    final next = flick ? v > 0 : _pos.value >= 0.5;
    _animatePos(
      next,
      flick ? SaddleSpring.bouncy : SaddleSpring.snappy,
      velocity: flick ? v / _travel : 0,
    );
    if (next != widget.value) {
      _toggleTo(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final offTrack = Color.alphaBlend(c.strokeStrong, c.surface);

    final visual = AnimatedBuilder(
      animation: Listenable.merge([_pos, _press]),
      builder: (context, _) {
        final p = _pos.value;
        final cp = p.clamp(0.0, 1.0);
        final stretch = _stretch * _press.value.clamp(0.0, 1.2);
        final left = _pad + p * _travel - stretch * cp;
        return SizedBox(
          width: _trackW,
          height: _trackH,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: Color.lerp(offTrack, c.accent, cp),
              shape: const StadiumBorder(),
            ),
            child: Stack(
              children: [
                Positioned(
                  left: left,
                  top: _pad,
                  width: _thumb + stretch,
                  height: _thumb,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: Color.lerp(c.inkSecondary, c.onAccent, cp),
                      shape: const StadiumBorder(),
                      shadows: m.shadowLow,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    return Semantics(
      container: true,
      toggled: widget.value,
      enabled: _enabled,
      label: widget.semanticLabel,
      onTap: _enabled ? _onTap : null,
      excludeSemantics: true,
      child: Opacity(
        opacity: _enabled ? 1 : 0.4,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: _enabled ? (_) => _setPressed(true) : null,
          onTapUp: _enabled ? (_) => _setPressed(false) : null,
          onTapCancel: _enabled
              ? () {
                  if (!_dragging) {
                    _setPressed(false);
                  }
                }
              : null,
          onTap: _enabled ? _onTap : null,
          onHorizontalDragStart: _enabled ? _onDragStart : null,
          onHorizontalDragUpdate: _enabled ? _onDragUpdate : null,
          onHorizontalDragEnd: _enabled ? _onDragEnd : null,
          child: SizedBox(
            width: _trackW + SaddleSpacing.sm,
            height: SaddleSpacing.minTouchTarget,
            child: Center(child: visual),
          ),
        ),
      ),
    );
  }
}
