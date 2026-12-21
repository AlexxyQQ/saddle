import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'saddle_nav_destination.dart';
import 'saddle_sliding_nav.dart';

class SaddleNavRail extends StatelessWidget {
  const SaddleNavRail({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
    this.width = 88,
  });

  static const double slotExtent = 72;

  final List<SaddleNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final double width;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    return Material(
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface,
          border: Border(right: BorderSide(color: c.stroke, width: 0.5)),
        ),
        child: SafeArea(
          right: false,
          child: SizedBox(
            width: width,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.only(top: SaddleSpacing.md),
                child: SaddleSlidingNav(
                  destinations: destinations,
                  selectedIndex: selectedIndex,
                  onSelected: onSelected,
                  vertical: true,
                  crossExtent: width,
                  slot: slotExtent,
                  indicatorPadding: const EdgeInsets.symmetric(
                    horizontal: SaddleSpacing.md,
                    vertical: SaddleSpacing.xs,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
