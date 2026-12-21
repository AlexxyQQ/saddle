import 'package:flutter/material.dart';

import '../motion/shimmer.dart';
import '../tokens/tokens.dart';
import 'saddle_skeleton.dart';
import 'saddle_skeleton_colors.dart';

class SaddleSkeletonList extends StatelessWidget {
  const SaddleSkeletonList({
    super.key,
    this.itemCount = 5,
    this.padding = SaddleSpacing.screenInsets,
    this.showLeading = true,
  });

  final int itemCount;
  final EdgeInsetsGeometry padding;
  final bool showLeading;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final base = saddleSkeletonBase(c);
    final highlight = saddleSkeletonHighlight(c);
    return Padding(
      padding: padding,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < itemCount; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: SaddleSpacing.sm),
              child: DecoratedBox(
                decoration: ShapeDecoration(
                  color: c.surface,
                  shape: SaddleRadii.shape(
                    SaddleRadii.md,
                    side: BorderSide(color: c.stroke),
                  ),
                ),
                child: Padding(
                  padding: SaddleSpacing.cardInsetsCompact,
                  child: Shimmer(
                    baseColor: base,
                    highlightColor: highlight,
                    child: Row(
                      children: [
                        if (showLeading) ...[
                          const SaddleSkeleton.circle(shimmer: false),
                          const SizedBox(width: SaddleSpacing.md),
                        ],
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SaddleSkeleton.line(
                                width: 160,
                                height: 14,
                                shimmer: false,
                              ),
                              SizedBox(height: SaddleSpacing.sm),
                              SaddleSkeleton.line(width: 96, shimmer: false),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
