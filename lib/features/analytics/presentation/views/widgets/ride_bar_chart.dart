import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';
import '../../formatters/chart_resampler.dart';
import 'chart_scrub.dart';
import 'ride_bar_chart_painter.dart';

class RideBarChart extends StatefulWidget {
  const RideBarChart({
    required this.values,
    required this.labels,
    required this.semanticsLabel,
    this.height = 160,
    this.valueLabel,
    super.key,
  });

  final List<double> values;
  final List<String> labels;
  final String semanticsLabel;
  final double height;

  final String Function(int index, double value)? valueLabel;

  @override
  State<RideBarChart> createState() => _RideBarChartState();
}

class _RideBarChartState extends State<RideBarChart>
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
    _to = widget.values;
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
      unawaited(_enter.springTo(1));
    }
    _started = true;
  }

  @override
  void didUpdateWidget(RideBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (listEquals(oldWidget.values, widget.values)) {
      return;
    }
    final shown = _blend();
    _to = widget.values;
    _from = ChartResampler.bars(source: shown, count: _to.length);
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

  List<double> _blend() {
    final t = _morph.value;
    return [
      for (var i = 0; i < _to.length; i++)
        (i < _from.length ? _from[i] : 0.0) +
            (_to[i] - (i < _from.length ? _from[i] : 0.0)) * t,
    ];
  }

  void _scrubTo(double x) {
    if (_to.isEmpty) {
      return;
    }
    final clamped = x.clamp(0.0, _width);
    final index = (clamped / _width * _to.length).floor().clamp(
      0,
      _to.length - 1,
    );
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
    final valueLabel =
        widget.valueLabel ?? (_, value) => value.toStringAsFixed(1);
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
                  painter: RideBarChartPainter(
                    from: _from,
                    to: _to,
                    labels: widget.labels,
                    enter: _enter,
                    morph: _morph,
                    selection: _selection,
                    scrub: _scrub,
                    valueLabel: valueLabel,
                    barColor: c.accent,
                    axisColor: c.stroke,
                    labelStyle: t.caption.copyWith(color: c.inkTertiary),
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
