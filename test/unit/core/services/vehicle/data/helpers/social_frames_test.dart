import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/social_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/social_counts.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  test('counts are packed and the frame carries a checksum', () {
    final frame = SocialFrames.encode(
      model: VehicleModel.ntorqU716,
      counts: const SocialCounts(
        whatsappMessages: 3,
        whatsappChats: 2,
        facebook: 5,
        instagram: 9,
      ),
    )!;
    expect(frame.sublist(0, 5), [0x5B, 0x9C, 0x1A, 0x55, 0x09]);
    expect(frame.take(19).reduce((a, b) => a + b) % 256, 255);
    expect(frame.last, 0xFF);
  });

  test('chat and message counts are masked', () {
    final frame = SocialFrames.encode(
      model: VehicleModel.jupiterU279,
      counts: const SocialCounts(
        whatsappMessages: 40,
        whatsappChats: 9,
        facebook: 17,
      ),
    )!;
    expect(frame[2], 8 << 3 | 1);
    expect(frame[3], 0x11);
  });

  test('chats without messages and empty counts are zero', () {
    final frame = SocialFrames.encode(
      model: VehicleModel.apacheRr310,
      counts: const SocialCounts(whatsappChats: 4),
    )!;
    expect(frame.sublist(2, 5), [0, 0, 0]);
  });

  test('only the observed models have a social frame', () {
    for (final model in VehicleModel.values) {
      final frame = SocialFrames.encode(
        model: model,
        counts: const SocialCounts(instagram: 1),
      );
      expect(
        frame == null,
        !model.capabilities.socialFrame,
        reason: model.name,
      );
    }
    expect(VehicleModel.raider.capabilities.socialFrame, isFalse);
    expect(VehicleModel.apacheU449.capabilities.socialFrame, isFalse);
    expect(VehicleModel.apacheN597.capabilities.socialFrame, isTrue);
  });
}
