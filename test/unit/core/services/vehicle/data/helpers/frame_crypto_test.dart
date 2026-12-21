import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_checksum.dart';
import 'package:saddle/core/services/vehicle/data/helpers/frame_crypto.dart';
import 'package:saddle/core/services/vehicle/data/helpers/status_frames.dart';
import 'package:saddle/core/services/vehicle/data/helpers/text_frames.dart';
import 'package:saddle/core/services/vehicle/domain/entities/phone_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';

void main() {
  List<int> bytes(String hex) =>
      hex.split(' ').map((s) => int.parse(s, radix: 16)).toList();
  String hex(List<int> frame) =>
      frame.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
  const phone = PhoneStatus(batteryPercent: 85, signalLevel: 3, networkType: 4);
  List<int> status(VehicleModel model) => StatusFrames.encode(
    model: model,
    phone: phone,
    now: DateTime(2026, 11, 4, 21, 5, 7),
    temperatureC: 30,
  );
  final navControl = bytes(
    '5a 4e 01 2c 00 0a 01 11 70 0a 01 01 00 00 01 00 00 00 00 ff',
  );
  final navText = TextFrames.text(did: 0x4F, value: 'Turn right');

  test('U716 frames go out with bytes 2..18 XORed with 0xEB', () {
    expect(
      hex(
        FrameCrypto.xor(
          frame: status(VehicleModel.ntorqU716),
          key: VehicleModel.ntorqU716.txXor,
        ),
      ),
      '5b 4a de 14 f5 eb e2 ee ec eb eb ef ef e0 f1 eb eb eb 14 ff',
    );
  });

  test('U577 premium uses 0xEA both ways and XOR undoes itself', () {
    final control = bytes(
      '5a 4e 01 2c 00 0a 01 11 70 10 01 00 00 00 00 00 00 00 00 ff',
    );
    final wire = FrameCrypto.encode(
      model: VehicleModel.ntorqU577Premium,
      frame: control,
    );
    expect(
      hex(wire),
      '5a 4e eb c6 ea e0 eb fb 9a fa eb ea ea ea ea ea ea ea ea ff',
    );
    expect(
      FrameCrypto.decode(model: VehicleModel.ntorqU577Premium, frame: wire),
      control,
    );
  });

  test('plain models and short frames are not XORed', () {
    final short = [0x5A, 0x29, 1];
    expect(identical(FrameCrypto.xor(frame: short, key: 0xEA), short), isTrue);
    final plain = status(VehicleModel.ntorqU812);
    expect(
      identical(
        FrameCrypto.encode(model: VehicleModel.ntorqU812, frame: plain),
        plain,
      ),
      isTrue,
    );
  });

  test('detection ignores XOR', () {
    final wifi = bytes(
      '5a 29 01 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 00 ff',
    );
    final wire = FrameCrypto.xor(frame: wifi, key: 0xEA);
    expect(
      hex(wire),
      '5a 29 eb ea ea ea ea ea ea ea ea ea ea ea ea ea ea ea ea ff',
    );
    expect(VehicleModel.detect(frame: wire), VehicleModel.detect(frame: wifi));
  });

  test('the Raider firmware letter picks the XOR', () {
    expect(FrameCrypto.raiderLegacyFirmware(name: 'TVSRDB1'), isFalse);
    expect(FrameCrypto.raiderLegacyFirmware(name: 'TVSRDSL9'), isFalse);
    expect(FrameCrypto.raiderLegacyFirmware(name: 'TVSRDA1'), isTrue);
    expect(FrameCrypto.raiderLegacyFirmware(name: 'TVS'), isTrue);
    expect(FrameCrypto.raiderLegacyFirmware(name: null), isTrue);
  });

  test('Raider frames XOR by kind', () {
    const r = VehicleModel.raider;
    final st = status(r);
    final song = FrameChecksum.apply(
      frame: TextFrames.text(did: 0x62, value: 'Song'),
    );
    expect(identical(FrameCrypto.encode(model: r, frame: st), st), isTrue);
    expect(
      FrameCrypto.encode(model: r, frame: st, legacyFirmware: true),
      FrameCrypto.xor(frame: st, key: 0xED),
    );
    for (final frame in [navControl, navText]) {
      expect(
        identical(
          FrameCrypto.encode(model: r, frame: frame, legacyFirmware: true),
          frame,
        ),
        isTrue,
      );
    }
    expect(
      FrameCrypto.encode(model: r, frame: song),
      FrameCrypto.xor(frame: song, key: 0xED),
    );
    expect(
      FrameCrypto.decode(
        model: r,
        frame: FrameCrypto.encode(model: r, frame: st, legacyFirmware: true),
        legacyFirmware: true,
      ),
      st,
    );
  });

  test('Apache navigation is checksummed then XORed', () {
    const m = VehicleModel.apacheU449;
    final wire = FrameCrypto.encode(model: m, frame: navControl);
    final checksummed = FrameChecksum.apply(frame: navControl);
    expect(wire, FrameCrypto.xor(frame: checksummed, key: 0xEB));
    expect(FrameCrypto.decode(model: m, frame: wire), checksummed);
    final st = status(m);
    expect(
      FrameCrypto.encode(model: m, frame: st),
      FrameCrypto.xor(frame: st, key: 0xEB),
    );
    expect(
      identical(
        FrameCrypto.decode(model: VehicleModel.apacheN597, frame: st),
        st,
      ),
      isTrue,
    );
  });

  test('Ronin navigation is checksummed then XORed', () {
    expect(
      FrameCrypto.encode(model: VehicleModel.ronin, frame: navControl),
      FrameCrypto.xor(frame: FrameChecksum.apply(frame: navControl), key: 0xEB),
    );
  });

  test('iQube keys', () {
    final st = status(VehicleModel.iqubeU467);
    expect(
      FrameCrypto.encode(model: VehicleModel.iqubeU467, frame: st),
      FrameCrypto.xor(frame: st, key: 0xEB),
    );
    expect(
      identical(
        FrameCrypto.decode(model: VehicleModel.iqubeU467, frame: st),
        st,
      ),
      isTrue,
    );
    expect(
      identical(
        FrameCrypto.encode(model: VehicleModel.iqubeU546, frame: st),
        st,
      ),
      isTrue,
    );
  });
}
