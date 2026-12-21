import 'frame_ids.dart';

abstract final class FrameBuilder {
  static const int size = 20;
  static const int textMax = 17;

  static List<int> frame({
    required int start,
    required int did,
    required List<int> payload,
  }) {
    final out = List<int>.filled(size, 0);
    out[0] = start & 0xFF;
    out[1] = did & 0xFF;
    for (var i = 0; i < payload.length && i < size - 3; i++) {
      out[i + 2] = payload[i] & 0xFF;
    }
    out[size - 1] = FrameIds.end;
    return out;
  }

  static int byte({required int value}) => value & 0xFF;

  static int clamp({required int value, required int min, required int max}) =>
      value.clamp(min, max) & 0xFF;
}
