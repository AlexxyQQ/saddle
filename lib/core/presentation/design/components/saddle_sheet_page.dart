import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/haptics.dart';
import '../motion/saddle_motion.dart';
import '../motion/saddle_springs.dart';
import '../motion/spring_controller.dart';
import '../tokens/tokens.dart';
import 'saddle_sheet.dart';
import 'saddle_sheet_body.dart';
import 'saddle_sheet_metrics.dart';
import 'saddle_sheet_route.dart';

class SaddleSheetPage<T> extends StatefulWidget {
  const SaddleSheetPage({required this.route, super.key});

  final SaddleSheetRoute<T> route;

  @override
  State<SaddleSheetPage<T>> createState() => _SaddleSheetPageState<T>();
}

class _SaddleSheetPageState<T> extends State<SaddleSheetPage<T>>
    with TickerProviderStateMixin {
  static const SaddleSpring _closeSpring = SaddleSpring.snappy;

  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _expand = AnimationController.unbounded(
    vsync: this,
  );
  final SaddleSheetMetrics _metrics = SaddleSheetMetrics();
  bool _closing = false;
  bool _opened = false;
  bool _reduced = false;
  double _raw = 0;

  SaddleSheetRoute<T> get _route => widget.route;

  @override
  void initState() {
    super.initState();
    _route.animation?.addStatusListener(_routeStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = SaddleMotion.reduced(context);
    if (!_opened) {
      _opened = true;
      _open();
    }
  }

  @override
  void dispose() {
    _route.animation?.removeStatusListener(_routeStatus);
    _pos.dispose();
    _expand.dispose();
    super.dispose();
  }

  TickerFuture _animate(
    AnimationController controller,
    double target, {
    SaddleSpring spring = SaddleSpring.sheet,
    double velocity = 0,
  }) {
    if (_reduced) {
      return controller.animateTo(
        target,
        duration: SaddleMotion.quick,
        curve: Curves.easeOut,
      );
    }
    return controller.springTo(target, spring: spring, velocity: velocity);
  }

  void _open() => unawaited(_animate(_pos, 1));

  void _routeStatus(AnimationStatus status) {
    if (status == AnimationStatus.reverse && !_closing && mounted) {
      _closing = true;
      unawaited(_animate(_pos, 0, spring: _closeSpring));
    }
  }

  void _dismiss({double velocity = 0}) {
    if (_closing) {
      return;
    }
    _closing = true;
    unawaited(
      _animate(_pos, 0, spring: _closeSpring, velocity: velocity).then((_) {
        if (mounted && _closing && _pos.value < 0.02) {
          _route.popInstant();
        }
      }),
    );
  }

  void _dismissFromUser() {
    if (_route.isDismissible) {
      _dismiss();
    }
  }

  double get _height => math.max(1, _metrics.height);

  double get _range =>
      _route.expandable ? math.max(0, _fullHeight - _metrics.natural) : 0;

  double _fullHeight = 0;

  static double _rubber(double over, double dim) =>
      (over * dim * 0.55) / (dim + 0.55 * over.abs());

  static double _project(double velocity, {double rate = 0.998}) =>
      (velocity / 1000) * rate / (1 - rate);

  void _dragStart(DragStartDetails details) {
    if (_closing && _pos.value < 0.02) {
      return;
    }
    _pos.stop();
    _expand.stop();
    _closing = false;
    final range = _range;
    final h = _height;
    if (_pos.value < 1) {
      _raw = (_pos.value - 1) * h;
    } else {
      _raw = _expand.value.clamp(0.0, 1.0) * range + (_pos.value - 1) * h;
    }
  }

  void _dragUpdate(DragUpdateDetails details) {
    _raw -= details.delta.dy;
    final h = _height;
    final range = _range;
    if (_raw >= 0) {
      final e = range > 0 ? math.min(_raw, range) / range : 0.0;
      final over = range > 0 ? math.max(0.0, _raw - range) : _raw;
      _expand.value = e;
      _pos.value = 1 + _rubber(over, h) / h;
    } else {
      _expand.value = 0;
      _pos.value = _route.isDismissible
          ? 1 + _raw / h
          : 1 - _rubber(-_raw, h) / h;
    }
  }

  void _dragEnd(DragEndDetails details) {
    final vy = details.velocity.pixelsPerSecond.dy;
    final h = _height;
    final range = _range;
    final projected = _raw + _project(-vy);

    final candidates = <double, String>{
      0: 'fit',
      if (range > 0) range: 'full',
      if (_route.isDismissible) -h: 'dismiss',
    };
    var best = 0.0;
    var bestDist = double.infinity;
    candidates.forEach((point, _) {
      final dist = (point - projected).abs();
      if (dist < bestDist) {
        bestDist = dist;
        best = point;
      }
    });

    if (_route.isDismissible && best == -h) {
      _dismiss(velocity: -vy / h);
      return;
    }
    final goFull = range > 0 && best == range;
    if (goFull != (_expand.value > 0.5)) {
      unawaited(Haptics.play(SaddleHaptic.selection));
    }
    unawaited(_animate(_pos, 1, velocity: -vy / h));
    unawaited(
      _animate(
        _expand,
        goFull ? 1 : 0,
        velocity: range > 0 && _raw >= 0 && _raw <= range ? -vy / range : 0,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final mq = MediaQuery.of(context);
    final available = mq.size.height - mq.viewInsets.bottom;
    _fullHeight = available - mq.padding.top;
    final maxHeight = _route.expandable ? _fullHeight : _fullHeight - 12;
    final keyboardUp = mq.viewInsets.bottom > 0;

    final content = MediaQuery.removePadding(
      context: context,
      removeTop: true,
      removeBottom: true,
      child: MediaQuery.removeViewInsets(
        context: context,
        removeBottom: true,
        child: RepaintBoundary(
          child: SaddleSheet(
            showDragHandle: _route.showDragHandle,
            bottomPadding: keyboardUp ? 0 : mq.padding.bottom,
            child: Builder(builder: _route.builder),
          ),
        ),
      ),
    );

    final scrim = AnimatedBuilder(
      animation: _pos,
      builder: (context, _) => ColoredBox(
        color: c.scrim.withValues(
          alpha: m.scrimOpacity * _pos.value.clamp(0.0, 1.0),
        ),
      ),
    );

    final sheet = AnimatedBuilder(
      animation: _pos,
      child: AnimatedBuilder(
        animation: _expand,
        child: content,
        builder: (context, child) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: -320,
              child: ColoredBox(color: c.surfaceRaised),
            ),
            SaddleSheetBody(
              metrics: _metrics,
              expansion: _expand.value,
              maxHeight: maxHeight,
              fullHeight: _fullHeight,
              child: child,
            ),
          ],
        ),
      ),
      builder: (context, child) {
        final p = _pos.value;
        if (_reduced) {
          return Opacity(opacity: p.clamp(0.0, 1.0), child: child);
        }
        return FractionalTranslation(
          translation: Offset(0, 1 - p),
          child: child,
        );
      },
    );

    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _dismissFromUser();
        }
      },
      child: Semantics(
        onDismiss: _route.isDismissible ? _dismiss : null,
        explicitChildNodes: true,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Semantics(
              label: _route.isDismissible ? _route.barrierLabel : null,
              button: _route.isDismissible,
              onTap: _route.isDismissible ? _dismiss : null,
              excludeSemantics: true,
              child: GestureDetector(
                key: const Key('saddle_sheet_barrier'),
                behavior: HitTestBehavior.opaque,
                onTap: _dismissFromUser,
                child: scrim,
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(bottom: mq.viewInsets.bottom),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: GestureDetector(
                    key: const Key('saddle_sheet_surface'),
                    onVerticalDragStart: _route.enableDrag ? _dragStart : null,
                    onVerticalDragUpdate: _route.enableDrag
                        ? _dragUpdate
                        : null,
                    onVerticalDragEnd: _route.enableDrag ? _dragEnd : null,
                    child: sheet,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
