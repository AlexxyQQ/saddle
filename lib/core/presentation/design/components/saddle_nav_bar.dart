import 'dart:ui';

import 'package:flutter/material.dart';

import '../tokens/tokens.dart';
import 'saddle_nav_destination.dart';
import 'saddle_sliding_nav.dart';

export 'saddle_nav_destination.dart';
export 'saddle_nav_rail.dart';

class SaddleNavBar extends StatelessWidget {
  const SaddleNavBar({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  static const double barHeight = 64;

  final List<SaddleNavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final m = SaddleMaterials.of(context);
    final inset = MediaQuery.paddingOf(context).bottom;
    return Material(
      type: MaterialType.transparency,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          SaddleSpacing.screenGutter,
          0,
          SaddleSpacing.screenGutter,
          inset > 0 ? inset : SaddleSpacing.md,
        ),
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ClipRRect(
              borderRadius: SaddleRadii.xlAll,
              child: BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: m.blurThick,
                  sigmaY: m.blurThick,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.glassFill,
                    borderRadius: SaddleRadii.xlAll,
                    border: Border.all(color: c.glassBorder, width: 0.5),
                  ),
                  child: SaddleSlidingNav(
                    destinations: destinations,
                    selectedIndex: selectedIndex,
                    onSelected: onSelected,
                    vertical: false,
                    crossExtent: barHeight,
                    indicatorPadding: const EdgeInsets.symmetric(
                      horizontal: SaddleSpacing.sm - 2,
                      vertical: SaddleSpacing.sm,
                    ),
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
