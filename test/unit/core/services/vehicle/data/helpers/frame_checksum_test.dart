import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_builder.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_checksum.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_ids.dart';

void main() {
  String hex(List<int> frame) =>
      frame.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  List<int> social(List<int> payload) => FrameChecksum.apply(
    frame: FrameBuilder.frame(
      start: FrameIds.start,
      did: FrameIds.social,
      payload: payload,
    ),
  );

  test('byte 18 is 255 minus the sum of bytes 0..17', () {
    final frame = social([0x2A, 0x33, 0x09]);
    expect(
      hex(frame),
      '5b 9c 2a 33 09 00 00 00 00 00 00 00 00 00 00 00 00 00 a2 ff',
    );
    expect(frame[18], 0xA2);
    expect(frame[19], 0xFF);
  });

  test('a full payload wraps the sum', () {
    expect(
      hex(social([0xFF, 0xFF, 0xFF])),
      '5b 9c ff ff ff 00 00 00 00 00 00 00 00 00 00 00 00 00 0b ff',
    );
  });

  test('a short frame is padded before the checksum', () {
    final frame = FrameChecksum.apply(frame: [0x5B, 0x9C]);
    expect(frame, hasLength(20));
    expect(frame[18], 255 - (0x5B + 0x9C) % 256);
  });
}
