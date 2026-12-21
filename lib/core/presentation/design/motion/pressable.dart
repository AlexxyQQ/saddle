import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'haptics.dart';
import 'press_gesture_recognizer.dart';
import 'saddle_motion.dart';
import 'saddle_springs.dart';
import 'spring_controller.dart';

class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    super.key,
    this.onTap,
    this.onLongPress,
    this.pressedScale = 0.96,
    this.pressedOpacity = 1,
    this.haptic,
    this.pressSpring = SaddleSpring.snappy,
    this.releaseSpring = SaddleSpring.snappy,
    this.cancelSlop = 10,
    this.semanticLabel,
    this.focusColor,
    this.focusBorderRadius = const BorderRadius.all(Radius.circular(12)),
    this.mouseCursor = SystemMouseCursors.click,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double pressedScale;
  final double pressedOpacity;
  final SaddleHaptic? haptic;
  final SaddleSpring pressSpring;
  final SaddleSpring releaseSpring;
  final double cancelSlop;
  final String? semanticLabel;
  final Color? focusColor;
  final BorderRadius focusBorderRadius;
  final MouseCursor mouseCursor;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool _down = false;
  bool _engaged = false;
  bool _reduced = false;
  bool _focusHighlight = false;

  bool get _enabled => widget.onTap != null || widget.onLongPress != null;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _sync() {
    final target = _down && _engaged ? 1.0 : 0.0;
    if (_reduced) {
      _controller.snapTo(target);
      return;
    }
    unawaited(
      _controller.springTo(
        target,
        spring: target == 1 ? widget.pressSpring : widget.releaseSpring,
      ),
    );
  }

  void _handleDown(PointerDownEvent event) {
    if (!_enabled) {
      return;
    }
    _down = true;
    _engaged = true;
    _sync();
  }

  void _handleMove(PointerMoveEvent event) {
    if (!_down) {
      return;
    }
    final size = context.size;
    if (size == null) {
      return;
    }
    final inside = (Offset.zero & size)
        .inflate(widget.cancelSlop)
        .contains(event.localPosition);
    if (inside != _engaged) {
      _engaged = inside;
      _sync();
    }
  }

  void _handleRelease() {
    if (!_down) {
      return;
    }
    _down = false;
    _sync();
  }

  void _commit() {
    final haptic = widget.haptic;
    if (haptic != null) {
      unawaited(Haptics.play(haptic));
    }
    widget.onTap?.call();
  }

  void _handleTap() {
    if (_engaged) {
      _commit();
    }
  }

  void _handleLongPress() {
    if (!_engaged) {
      return;
    }
    unawaited(Haptics.play(SaddleHaptic.medium));
    widget.onLongPress?.call();
  }

  @override
  Widget build(BuildContext context) {
    _reduced = SaddleMotion.reduced(context);
    final enabled = _enabled;
    final scale = widget.pressedScale;
    final opacity = widget.pressedOpacity;
    final useScale = !_reduced && scale != 1;

    Widget content = AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final v = _controller.value;
        var result = child!;
        if (opacity < 1) {
          result = Opacity(
            opacity: (1 - (1 - opacity) * v).clamp(0.0, 1.0),
            child: result,
          );
        }
        if (useScale) {
          result = Transform.scale(scale: 1 - (1 - scale) * v, child: result);
        }
        return result;
      },
    );

    if (_focusHighlight) {
      content = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          borderRadius: widget.focusBorderRadius,
          border: Border.all(
            color: widget.focusColor ?? Theme.of(context).colorScheme.primary,
            width: 2,
          ),
        ),
        child: content,
      );
    }

    final gestures = <Type, GestureRecognizerFactory>{
      if (enabled)
        PressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<PressGestureRecognizer>(
              PressGestureRecognizer.new,
              (recognizer) => recognizer
                ..onUp = _handleTap
                ..onCancel = _handleRelease,
            ),
      if (widget.onLongPress != null)
        LongPressGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
              () => LongPressGestureRecognizer(),
              (recognizer) => recognizer.onLongPress = _handleLongPress,
            ),
    };

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      onTap: widget.onTap == null ? null : _commit,
      onLongPress: widget.onLongPress,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled ? widget.mouseCursor : MouseCursor.defer,
        onShowFocusHighlight: (value) {
          if (_focusHighlight != value) {
            setState(() => _focusHighlight = value);
          }
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _commit();
              return null;
            },
          ),
        },
        child: Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: _handleDown,
          onPointerMove: _handleMove,
          onPointerUp: (_) => _handleRelease(),
          onPointerCancel: (_) => _handleRelease(),
          child: RawGestureDetector(
            behavior: HitTestBehavior.opaque,
            gestures: gestures,
            child: content,
          ),
        ),
      ),
    );
  }
}
