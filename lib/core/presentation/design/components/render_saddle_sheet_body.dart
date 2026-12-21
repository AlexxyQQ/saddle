import 'package:flutter/rendering.dart';

import 'saddle_sheet_metrics.dart';

class RenderSaddleSheetBody extends RenderShiftedBox {
  RenderSaddleSheetBody({
    required SaddleSheetMetrics metrics,
    required double expansion,
    required double maxHeight,
    required double fullHeight,
  }) : _metrics = metrics,
       _expansion = expansion,
       _maxHeight = maxHeight,
       _fullHeight = fullHeight,
       super(null);

  SaddleSheetMetrics _metrics;
  double _expansion;
  double _maxHeight;
  double _fullHeight;

  set metrics(SaddleSheetMetrics value) => _metrics = value;

  set expansion(double value) {
    if (_expansion != value) {
      _expansion = value;
      markNeedsLayout();
    }
  }

  set maxHeight(double value) {
    if (_maxHeight != value) {
      _maxHeight = value;
      markNeedsLayout();
    }
  }

  set fullHeight(double value) {
    if (_fullHeight != value) {
      _fullHeight = value;
      markNeedsLayout();
    }
  }

  double _targetHeight(double natural) {
    final e = _expansion.clamp(0.0, 1.0);
    if (e <= 0 || _fullHeight <= natural) {
      return natural;
    }
    return natural + (_fullHeight - natural) * e;
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final child = this.child;
    if (child == null) {
      return constraints.smallest;
    }
    final w = constraints.maxWidth;
    final natural = child
        .getDryLayout(
          BoxConstraints(minWidth: w, maxWidth: w, maxHeight: _maxHeight),
        )
        .height;
    return constraints.constrain(Size(w, _targetHeight(natural)));
  }

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    final w = constraints.maxWidth;
    child.layout(
      BoxConstraints(minWidth: w, maxWidth: w, maxHeight: _maxHeight),
      parentUsesSize: true,
    );
    final natural = child.size.height;
    var h = natural;
    final target = _targetHeight(natural);
    if (target != natural) {
      h = target;
      child.layout(BoxConstraints.tightFor(width: w, height: h));
    }
    _metrics
      ..natural = natural
      ..height = h;
    size = constraints.constrain(Size(w, h));
    (child.parentData! as BoxParentData).offset = Offset.zero;
  }
}
