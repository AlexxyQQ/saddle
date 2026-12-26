import 'package:flutter/material.dart';

import '../../../../../core/presentation/design/design.dart';

class StatusMetricGrid extends StatelessWidget {
  const StatusMetricGrid({required this.children, super.key});

  static const double wideWidth = 720;
  static const double mediumWidth = 420;
  static const double largeTextScale = 1.4;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return LayoutBuilder(
      builder: (context, box) {
        final columns = scale > largeTextScale
            ? 1
            : box.maxWidth >= wideWidth
            ? 4
            : box.maxWidth >= mediumWidth
            ? 3
            : 2;
        final width =
            (box.maxWidth - SaddleSpacing.lg * (columns - 1)) / columns;
        return Wrap(
          spacing: SaddleSpacing.lg,
          runSpacing: SaddleSpacing.lg,
          children: [
            for (final child in children) SizedBox(width: width, child: child),
          ],
        );
      },
    );
  }
}
