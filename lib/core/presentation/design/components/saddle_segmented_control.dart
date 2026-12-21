import 'dart:async';

import 'package:flutter/material.dart';

import '../motion/motion.dart';
import '../tokens/tokens.dart';
import 'saddle_segment.dart';
import 'saddle_segment_label.dart';

export 'saddle_segment.dart';

class SaddleSegmentedControl<T> extends StatefulWidget {
  const SaddleSegmentedControl({
    required this.segments,
    required this.selected,
    required this.onChanged,
    super.key,
    this.keyPrefix,
    this.semanticLabel,
  }) : assert(segments.length > 0, 'segments must not be empty');

  final List<SaddleSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;

  final String? keyPrefix;
  final String? semanticLabel;

  @override
  State<SaddleSegmentedControl<T>> createState() =>
      _SaddleSegmentedControlState<T>();
}

class _SaddleSegmentedControlState<T> extends State<SaddleSegmentedControl<T>>
    with SingleTickerProviderStateMixin {
  static const double _pad = 3;
  static const double _height = 44;
  static const double _flickSpeed = 300;

  late final AnimationController _controller;
  bool _dragging = false;
  double _segmentWidth = 1;
  int _hapticIndex = 0;

  int get _count => widget.segments.length;
  int get _selectedIndex {
    final i = widget.segments.indexWhere((s) => s.value == widget.selected);
    return i < 0 ? 0 : i;
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(
      vsync: this,
      value: _selectedIndex.toDouble(),
    );
    _hapticIndex = _selectedIndex;
  }

  @override
  void didUpdateWidget(SaddleSegmentedControl<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_dragging && _controller.value != _selectedIndex) {
      _moveTo(_selectedIndex, SaddleSpring.smooth);
    }
    _hapticIndex = _selectedIndex;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _moveTo(int index, SaddleSpring spring, {double velocity = 0}) {
    if (SaddleMotion.reduced(context)) {
      _controller.snapTo(index.toDouble());
      return;
    }
    unawaited(
      _controller.springTo(
        index.toDouble(),
        spring: spring,
        velocity: velocity,
      ),
    );
  }

  int _nearest(double pos) => pos.round().clamp(0, _count - 1);

  int _indexAt(double dx) =>
      ((dx - _pad) / _segmentWidth).floor().clamp(0, _count - 1);

  void _buzz(int index) {
    if (index != _hapticIndex) {
      _hapticIndex = index;
      unawaited(Haptics.play(SaddleHaptic.selection));
    }
  }

  void _commit(int index) {
    _buzz(index);
    final value = widget.segments[index].value;
    if (value != widget.selected) {
      widget.onChanged(value);
    } else {
      _moveTo(index, SaddleSpring.smooth);
    }
  }

  void _onTapDown(TapDownDetails d) {
    final i = _indexAt(d.localPosition.dx);
    _moveTo(i, SaddleSpring.snappy);
  }

  void _onTapCancel() {
    if (!_dragging) {
      _moveTo(_selectedIndex, SaddleSpring.snappy);
    }
  }

  void _onTapUp(TapUpDetails d) => _commit(_indexAt(d.localPosition.dx));

  void _onDragStart(DragStartDetails d) {
    _dragging = true;
    _controller.stop();
  }

  void _onDragUpdate(DragUpdateDetails d) {
    final next = (_controller.value + d.delta.dx / _segmentWidth).clamp(
      0.0,
      (_count - 1).toDouble(),
    );
    _controller.value = next;
    _buzz(_nearest(next));
  }

  void _onDragEnd(DragEndDetails d) {
    _dragging = false;
    final vSeg = d.velocity.pixelsPerSecond.dx / _segmentWidth;
    final flick = d.velocity.pixelsPerSecond.dx.abs() > _flickSpeed;
    const rate = 0.99;
    final projected = _controller.value + (vSeg / 1000) * (rate / (1 - rate));
    final target = _nearest(flick ? projected : _controller.value);
    _buzz(target);
    final value = widget.segments[target].value;
    _moveTo(
      target,
      flick ? SaddleSpring.bouncy : SaddleSpring.snappy,
      velocity: flick ? vSeg : 0,
    );
    if (value != widget.selected) {
      widget.onChanged(value);
    }
  }

  String _name(int i) {
    final v = widget.segments[i].value;
    return v is Enum ? v.name : '$i';
  }

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final t = SaddleType.of(context);
    final m = SaddleMaterials.of(context);
    final selected = _selectedIndex;
    final unselectedStyle = t.callout.copyWith(color: c.inkSecondary);
    final selectedStyle = t.callout.copyWith(
      color: c.ink,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)],
    );

    return Semantics(
      container: true,
      label: widget.semanticLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: SaddleSpacing.minTouchTarget,
        ),
        child: Center(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = constraints.hasBoundedWidth
                  ? constraints.maxWidth
                  : _count * 96.0 + _pad * 2;
              _segmentWidth = (width - _pad * 2) / _count;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: _onTapDown,
                onTapUp: _onTapUp,
                onTapCancel: _onTapCancel,
                onHorizontalDragStart: _onDragStart,
                onHorizontalDragUpdate: _onDragUpdate,
                onHorizontalDragEnd: _onDragEnd,
                child: SizedBox(
                  width: width,
                  height: _height,
                  child: DecoratedBox(
                    decoration: ShapeDecoration(
                      color: c.surfaceSunken,
                      shape: SaddleRadii.shape(
                        SaddleRadii.md,
                        side: BorderSide(color: c.stroke),
                      ),
                    ),
                    child: AnimatedBuilder(
                      animation: _controller,
                      builder: (context, _) {
                        final pos = _controller.value;
                        return Stack(
                          children: [
                            Positioned(
                              left: _pad + pos * _segmentWidth,
                              top: _pad,
                              bottom: _pad,
                              width: _segmentWidth,
                              child: DecoratedBox(
                                decoration: ShapeDecoration(
                                  color: c.surfaceRaised,
                                  shape: SaddleRadii.shape(
                                    SaddleRadii.md - _pad,
                                    side: BorderSide(color: c.strokeStrong),
                                  ),
                                  shadows: m.shadowLow,
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(_pad),
                              child: Row(
                                children: [
                                  for (var i = 0; i < _count; i++)
                                    Expanded(
                                      child: SaddleSegmentLabel(
                                        key: widget.keyPrefix == null
                                            ? null
                                            : Key(
                                                '${widget.keyPrefix}_${_name(i)}',
                                              ),
                                        identifier: widget.keyPrefix == null
                                            ? null
                                            : '${widget.keyPrefix}_${_name(i)}',
                                        label: widget.segments[i].label,
                                        selected: i == selected,
                                        style: TextStyle.lerp(
                                          unselectedStyle,
                                          selectedStyle,
                                          (1 - (pos - i).abs()).clamp(0.0, 1.0),
                                        )!,
                                        onTap: () => _commit(i),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        );
                      },
                    ),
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
