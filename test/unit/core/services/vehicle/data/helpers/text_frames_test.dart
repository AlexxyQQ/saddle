import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_ids.dart';
import 'package:saddle/core/services/vehicle/data/helpers/text_frames.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  String hex(List<int> frame) =>
      frame.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');

  test('rider name is padded to twenty bytes', () {
    expect(
      hex(TextFrames.riderName(name: 'Ayaan')),
      '5b 52 41 79 61 61 6e 00 00 00 00 00 00 00 00 00 00 00 00 ff',
    );
  });

  test('line one is two characters shorter on prefixed displays', () {
    expect(TextFrames.lineOneWidth(), 17);
    expect(TextFrames.lineOneWidth(model: VehicleModel.ntorqSmartXonnect), 17);
    final prefixed = VehicleModel.values.firstWhere(
      (model) => model.family.prefixedLineOne,
    );
    expect(TextFrames.lineOneWidth(model: prefixed), 15);
  });

  test('text replaces symbols and truncates to seventeen characters', () {
    final frame = TextFrames.text(
      did: FrameIds.lineOne,
      value: 'Hi! this is way too long',
    );
    expect(frame, hasLength(20));
    expect(String.fromCharCodes(frame.sublist(2, 19)), 'HiX this is way t');
  });

  test('plain text turns punctuation into spaces', () {
    expect(TextFrames.plainText(value: 'WhatsApp: Mom'), 'WhatsApp Mom');
    expect(
      TextFrames.plainText(value: 'Hi, where are you?? 😀'),
      'Hi where are you',
    );
  });

  test('custom text lines', () {
    expect(
      hex(TextFrames.lineOne(value: 'Ride safe')),
      '5b 4c 52 69 64 65 20 73 61 66 65 00 00 00 00 00 00 00 00 ff',
    );
    expect(
      hex(TextFrames.lineTwo(value: 'KA12AB1234')),
      '5b 63 4b 41 31 32 41 42 31 32 33 34 00 00 00 00 00 00 00 ff',
    );
    expect(TextFrames.lineOne(value: 'Kesari@')[2], 0x4B);
  });

  test('Raider and Apache put the feedback pair before line one', () {
    expect(
      hex(TextFrames.lineOne(value: 'HELLO', model: VehicleModel.raider)),
      '5b 4c 00 00 48 45 4c 4c 4f 00 00 00 00 00 00 00 00 00 00 ff',
    );
    expect(
      hex(TextFrames.lineOne(value: 'HELLO')).substring(0, 20),
      '5b 4c 48 45 4c 4c 4f',
    );
    expect(
      hex(
        TextFrames.lineOne(value: 'HI', model: VehicleModel.apacheU796),
      ).substring(0, 17),
      '5b 4c 00 00 48 49',
    );
    expect(
      hex(
        TextFrames.lineOne(value: 'HI', model: VehicleModel.ronin),
      ).substring(0, 11),
      '5b 4c 48 49',
    );
  });
}
