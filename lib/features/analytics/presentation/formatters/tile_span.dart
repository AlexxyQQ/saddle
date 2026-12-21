abstract final class TileSpan {
  static int resolve({
    required int index,
    required int span,
    required int count,
    required int remainder,
    required int columns,
  }) =>
      index == count - 1 && remainder != 0 ? span + columns - remainder : span;
}
