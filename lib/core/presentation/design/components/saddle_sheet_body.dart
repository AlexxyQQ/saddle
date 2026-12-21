import 'package:flutter/material.dart';

import 'render_saddle_sheet_body.dart';
import 'saddle_sheet_metrics.dart';

class SaddleSheetBody extends SingleChildRenderObjectWidget {
  const SaddleSheetBody({
    required this.metrics,
    required this.expansion,
    required this.maxHeight,
    required this.fullHeight,
    super.key,
    super.child,
  });

  final SaddleSheetMetrics metrics;
  final double expansion;
  final double maxHeight;
  final double fullHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderSaddleSheetBody(
        metrics: metrics,
        expansion: expansion,
        maxHeight: maxHeight,
        fullHeight: fullHeight,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSaddleSheetBody renderObject,
  ) {
    renderObject
      ..metrics = metrics
      ..expansion = expansion
      ..maxHeight = maxHeight
      ..fullHeight = fullHeight;
  }
}
