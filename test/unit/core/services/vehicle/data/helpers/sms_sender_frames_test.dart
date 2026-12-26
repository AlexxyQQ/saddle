import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/sms_sender_frames.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  String text(List<int> frame) =>
      String.fromCharCodes(frame.sublist(2, 19).where((b) => b != 0));

  test('the sender goes in a 5B 53 frame without a checksum', () {
    final frame = SmsSenderFrames.encode(
      model: VehicleModel.ntorqSmartXonnect,
      sender: 'Mom',
    )!;
    expect(frame.sublist(0, 5), [0x5B, 0x53, 0x4D, 0x6F, 0x6D]);
    expect(frame.sublist(5, 19), everyElement(0));
    expect(frame.last, 0xFF);
  });

  test('a leading plus is dropped', () {
    expect(
      text(
        SmsSenderFrames.encode(
          model: VehicleModel.ntorqSmartXonnect,
          sender: '+9779812345',
        )!,
      ),
      '9779812345',
    );
  });

  test('SmartXonnect shows 17 characters, Raider and Ronin 16', () {
    const sender = '12345678901234567890';
    expect(
      text(
        SmsSenderFrames.encode(
          model: VehicleModel.ntorqSmartXonnect,
          sender: sender,
        )!,
      ),
      hasLength(17),
    );
    for (final model in [VehicleModel.raider, VehicleModel.ronin]) {
      expect(
        text(SmsSenderFrames.encode(model: model, sender: sender)!),
        hasLength(16),
      );
    }
  });

  test('models without the sender line get nothing', () {
    for (final model in [
      VehicleModel.ntorqU812,
      VehicleModel.apacheRr310,
      VehicleModel.iqubeU829,
    ]) {
      expect(SmsSenderFrames.encode(model: model, sender: 'Mom'), isNull);
    }
  });

  test('repeat timing follows the observed senders', () {
    expect(SmsSenderFrames.repeatCount, 8);
    expect(
      SmsSenderFrames.repeatGap(model: VehicleModel.raider),
      const Duration(milliseconds: 50),
    );
    expect(
      SmsSenderFrames.repeatGap(model: VehicleModel.ntorqSmartXonnect),
      const Duration(milliseconds: 100),
    );
  });
}
