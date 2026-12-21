import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../motion/saddle_motion.dart';
import '../motion/spring_controller.dart';
import '../tokens/tokens.dart';
import 'saddle_nav_destination.dart';
import 'saddle_nav_item.dart';

class SaddleSlidingNav extends StatefulWidget {
  const SaddleSlidingNav({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    required this.vertical,
    required this.crossExtent,
    required this.indicatorPadding,
    super.key,
    this.slot,
  });

  final List<SaddleNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool vertical;
  final double crossExtent;
  final EdgeInsets indicatorPadding;

  final double? slot;

  @override
  State<SaddleSlidingNav> createState() => _SaddleSlidingNavState();
}

class _SaddleSlidingNavState extends State<SaddleSlidingNav>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(
    vsync: this,
    value: widget.selectedIndex.toDouble(),
  );

  @override
  void didUpdateWidget(SaddleSlidingNav oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedIndex != widget.selectedIndex) {
      final target = widget.selectedIndex.toDouble();
      if (SaddleMotion.reduced(context)) {
        _pos.snapTo(target);
      } else {
        unawaited(_pos.springTo(target));
      }
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  Widget _body(double slot) {
    final c = SaddleColors.of(context);
    final vertical = widget.vertical;
    final count = widget.destinations.length;
    final indicatorSize = vertical
        ? Size(widget.crossExtent, slot)
        : Size(slot, widget.crossExtent);

    final indicator = AnimatedBuilder(
      animation: _pos,
      builder: (context, child) => Transform.translate(
        offset: vertical
            ? Offset(0, _pos.value * slot)
            : Offset(_pos.value * slot, 0),
        child: child,
      ),
      child: SizedBox.fromSize(
        size: indicatorSize,
        child: Padding(
          padding: widget.indicatorPadding,
          child: DecoratedBox(
            decoration: ShapeDecoration(
              color: c.accentSoft,
              shape: SaddleRadii.pillShape(),
            ),
          ),
        ),
      ),
    );

    final items = [
      for (var i = 0; i < count; i++)
        SizedBox.fromSize(
          size: indicatorSize,
          child: SaddleNavItem(
            destination: widget.destinations[i],
            index: i,
            selected: i == widget.selectedIndex,
            position: _pos,
            rail: vertical,
            onTap: () => widget.onSelected(i),
          ),
        ),
    ];

    return SizedBox(
      width: vertical ? widget.crossExtent : slot * count,
      height: vertical ? slot * count : widget.crossExtent,
      child: Stack(
        children: [
          Align(alignment: Alignment.topLeft, child: indicator),
          vertical ? Column(children: items) : Row(children: items),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final fixed = widget.slot;
    if (fixed != null) {
      return _body(fixed);
    }
    return LayoutBuilder(
      builder: (context, box) =>
          _body(box.maxWidth / math.max(1, widget.destinations.length)),
    );
  }
}
