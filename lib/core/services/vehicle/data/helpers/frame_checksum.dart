import 'frame_builder.dart';
import 'frame_ids.dart';

abstract final class FrameChecksum {
  static List<int> apply({required List<int> frame}) {
    final out = List<int>.filled(FrameBuilder.size, 0);
    for (var i = 0; i < frame.length && i < FrameBuilder.size; i++) {
      out[i] = frame[i] & 0xFF;
    }
    var sum = 0;
    for (var i = 0; i < FrameBuilder.size - 2; i++) {
      sum += out[i];
    }
    out[FrameBuilder.size - 2] = 255 - sum % 256;
    out[FrameBuilder.size - 1] = FrameIds.end;
    return out;
  }
}
