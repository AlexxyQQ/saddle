import 'package:flutter/foundation.dart';

@immutable
class ChartScrub {
  const ChartScrub({required this.x, required this.index});

  final double x;
  final int index;

  @override
  bool operator ==(Object other) =>
      other is ChartScrub && other.x == x && other.index == index;

  @override
  int get hashCode => Object.hash(x, index);
}
