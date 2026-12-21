import 'package:flutter/material.dart';

import '../motion/shimmer.dart';
import '../tokens/tokens.dart';
import 'saddle_skeleton_colors.dart';

export 'saddle_skeleton_list.dart';

class SaddleSkeleton extends StatelessWidget {
  const SaddleSkeleton._({
    required this.height,
    required this.radius,
    required this.shimmer,
    super.key,
    this.width,
  });

  const SaddleSkeleton.line({
    Key? key,
    double? width,
    double height = 12,
    bool shimmer = true,
  }) : this._(
         key: key,
         width: width,
         height: height,
         radius: height / 2,
         shimmer: shimmer,
       );

  const SaddleSkeleton.block({
    Key? key,
    double? width,
    double height = 96,
    double radius = SaddleRadii.md,
    bool shimmer = true,
  }) : this._(
         key: key,
         width: width,
         height: height,
         radius: radius,
         shimmer: shimmer,
       );

  const SaddleSkeleton.circle({Key? key, double size = 40, bool shimmer = true})
    : this._(
        key: key,
        width: size,
        height: size,
        radius: size / 2,
        shimmer: shimmer,
      );

  final double? width;
  final double height;
  final double radius;

  final bool shimmer;

  @override
  Widget build(BuildContext context) {
    final c = SaddleColors.of(context);
    final base = saddleSkeletonBase(c);
    final shape = ExcludeSemantics(
      child: SizedBox(
        width: width,
        height: height,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: base,
            borderRadius: BorderRadius.circular(radius),
          ),
        ),
      ),
    );
    if (!shimmer) {
      return shape;
    }
    return Shimmer(
      baseColor: base,
      highlightColor: saddleSkeletonHighlight(c),
      child: shape,
    );
  }
}
