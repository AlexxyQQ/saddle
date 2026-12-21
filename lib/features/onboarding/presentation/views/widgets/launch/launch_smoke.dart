import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'launch_smoke_painter.dart';
import 'launch_smoke_particle.dart';

class LaunchSmoke extends StatefulWidget {
  const LaunchSmoke({
    required this.progress,
    required this.launched,
    required this.origin,
    required this.color,
    required this.tint,
    super.key,
  });
  final double progress;
  final bool launched;
  final Offset origin;
  final Color color;
  final Color tint;
  @override
  State<LaunchSmoke> createState() => _LaunchSmokeState();
}

class _LaunchSmokeState extends State<LaunchSmoke>
    with SingleTickerProviderStateMixin {
  final _particles = <LaunchSmokeParticle>[];
  final _random = math.Random();
  final _frame = ValueNotifier(0);
  late final Ticker _ticker;
  late final ui.Image _puff;
  int _last = 0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick);
    _puff = LaunchSmokePainter.createPuff(color: widget.color);
  }

  @override
  void didUpdateWidget(LaunchSmoke oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_ticker.isActive && (widget.launched || widget.progress > .04)) {
      _last = -1;
      unawaited(_ticker.start());
    }
  }

  void _tick(Duration elapsed) {
    final frame = elapsed.inMicroseconds * 60 ~/ 1000000;
    for (var i = 0; i < math.min(frame - _last, 4); i++) {
      final launching = widget.launched;
      if (launching || (widget.progress > .04 && _random.nextDouble() < .8)) {
        final count = launching ? 4 : (widget.progress * 2).ceil();
        for (var i = 0; i < count; i++) {
          _particles.add(
            LaunchSmokeParticle(
              origin: widget.origin,
              burst: launching || widget.progress > .8,
              random: _random,
            ),
          );
        }
      }
      for (final p in _particles) {
        p.advance();
      }
      _particles.removeWhere((p) => p.alpha <= .005);
    }
    _last = frame;
    _frame.value++;
    if (_particles.isEmpty && !widget.launched && widget.progress <= .04) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    _puff.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: LaunchSmokePainter(
        particles: _particles,
        puff: _puff,
        tint: widget.tint,
        repaint: _frame,
      ),
    ),
  );
}
