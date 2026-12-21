import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../../domain/entities/chart_point.dart';
import '../../formatters/chart_resampler.dart';
import 'chart_scrub.dart';
import 'ride_line_chart_painter.dart';

class RideLineChart extends StatefulWidget {
  const RideLineChart({
    required this.points,
    required this.semanticsLabel,
    this.height = 180,
    this.valueLabel,
    super.key,
  });

  static const int samples = 120;

  static const int detents = 24;

  final List<ChartPoint> points;
  final String semanticsLabel;
  final double height;

  final String Function(double value)? valueLabel;

  @override
  State<RideLineChart> createState() => _RideLineChartState();
}

class _RideLineChartState extends State<RideLineChart>
    with TickerProviderStateMixin {
  late final AnimationController _enter;
  late final AnimationController _morph;
  late final AnimationController _selection;
  final ValueNotifier<ChartScrub?> _scrub = ValueNotifier<ChartScrub?>(null);
  late List<double> _from;
  late List<double> _to;
  double _width = 1;
  int _hapticIndex = -1;
  bool _started = false;
  bool _active = false;

  @override
  void initState() {
    super.initState();
    _to = ChartResampler.series(
      points: widget.points,
      samples: RideLineChart.samples,
    );
    _from = List<double>.filled(_to.length, 0);
    _enter = AnimationController.unbounded(vsync: this);
    _morph = AnimationController.unbounded(vsync: this, value: 1);
    _selection = AnimationController.unbounded(vsync: this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (SaddleMotion.reduced(context)) {
      _enter.snapTo(1);
      _morph.snapTo(1);
    } else if (!_started) {
      unawaited(_enter.springTo(1, spring: SaddleSpring.move));
    }
    _started = true;
  }

  @override
  void didUpdateWidget(RideLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(oldWidget.points, widget.points)) {
      return;
    }
    final t = _morph.value;
    final shown = [
      for (var i = 0; i < _to.length; i++)
        (i < _from.length ? _from[i] : 0.0) +
            (_to[i] - (i < _from.length ? _from[i] : 0.0)) * t,
    ];
    final next = ChartResampler.series(
      points: widget.points,
      samples: RideLineChart.samples,
    );
    _from = shown.length == next.length
        ? shown
        : List<double>.filled(next.length, 0);
    _to = next;
    _scrub.value = null;
    if (SaddleMotion.reduced(context)) {
      _morph.snapTo(1);
    } else {
      _morph.value = 0;
      unawaited(_morph.springTo(1));
    }
  }

  @override
  void dispose() {
    _enter.dispose();
    _morph.dispose();
    _selection.dispose();
    _scrub.dispose();
    super.dispose();
  }

  void _scrubTo(double x) {
    if (_to.isEmpty) {
      return;
    }
    final clamped = x.clamp(0.0, _width);
    final index = (clamped / _width * (RideLineChart.detents - 1)).round();
    if (index != _hapticIndex) {
      _hapticIndex = index;
      unawaited(Haptics.play(SaddleHaptic.selection));
    }
    _scrub.value = ChartScrub(x: clamped, index: index);
    if (!_active) {
      _active = true;
      if (SaddleMotion.reduced(context)) {
        _selection.snapTo(1);
      } else {
        unawaited(_selection.springTo(1, spring: SaddleSpring.snappy));
      }
    }
  }

  void _end() {
    _active = false;
    _hapticIndex = -1;
    if (SaddleMotion.reduced(context)) {
      _selection.snapTo(0);
    } else {
      unawaited(_selection.springTo(0, spring: SaddleSpring.snappy));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final valueLabel = widget.valueLabel ?? (value) => value.round().toString();
    return Semantics(
      label: widget.semanticsLabel,
      image: true,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: LayoutBuilder(
            builder: (context, box) {
              _width = box.maxWidth.isFinite && box.maxWidth > 0
                  ? box.maxWidth
                  : 1;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) => _scrubTo(details.localPosition.dx),
                onTapUp: (_) => _end(),
                onTapCancel: _end,
                onHorizontalDragStart: (details) =>
                    _scrubTo(details.localPosition.dx),
                onHorizontalDragUpdate: (details) =>
                    _scrubTo(details.localPosition.dx),
                onHorizontalDragEnd: (_) => _end(),
                onHorizontalDragCancel: _end,
                child: CustomPaint(
                  painter: RideLineChartPainter(
                    from: _from,
                    to: _to,
                    enter: _enter,
                    morph: _morph,
                    selection: _selection,
                    scrub: _scrub,
                    valueLabel: valueLabel,
                    lineColor: c.accent,
                    axisColor: c.stroke,
                    markerRing: c.surface,
                    calloutStyle: t.numeric.copyWith(
                      color: c.ink,
                      fontSize: 13,
                    ),
                    calloutFill: c.surfaceRaised,
                    calloutBorder: c.strokeStrong,
                    textDirection: Directionality.of(context),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
