import '../../domain/enums/vehicle_family.dart';
import '../../domain/enums/vehicle_model.dart';
import 'frame_builder.dart';
import 'frame_checksum.dart';

abstract final class FrameCrypto {
  static const int raiderKey = 0xED;
  static const Set<int> _navIds = {0x5A4E, 0x5B4F};
  static const Set<int> _raiderMusicIds = {0x5B62, 0x5B65, 0x5B60};

  static List<int> xor({required List<int> frame, required int? key}) {
    if (key == null || frame.length < 4) {
      return frame;
    }
    final out = List<int>.of(frame);
    for (var i = 2; i <= frame.length - 2; i++) {
      out[i] = (out[i] ^ key) & 0xFF;
    }
    return out;
  }

  static bool raiderLegacyFirmware({required String? name}) {
    if (name == null || name.length < 7) {
      return true;
    }
    final letter = name.codeUnitAt(5);
    return letter < 0x42 || letter > 0x53;
  }

  static int _id(List<int> frame) =>
      frame.length < 2 ? -1 : (frame[0] & 0xFF) << 8 | frame[1] & 0xFF;

  static List<int> encode({
    required VehicleModel model,
    required List<int> frame,
    bool legacyFirmware = false,
  }) => switch (model.family) {
    VehicleFamily.n360 when _navIds.contains(_id(frame)) => frame,
    VehicleFamily.n360
        when _raiderMusicIds.contains(_id(frame)) || legacyFirmware =>
      xor(frame: frame, key: raiderKey),
    VehicleFamily.n360 => frame,
    VehicleFamily.apache || VehicleFamily.ronin => xor(
      frame: _navIds.contains(_id(frame)) && frame.length == FrameBuilder.size
          ? FrameChecksum.apply(frame: frame)
          : frame,
      key: model.txXor,
    ),
    VehicleFamily.ntorq ||
    VehicleFamily.jupiter ||
    VehicleFamily.smartXonnect ||
    VehicleFamily.iqube => xor(frame: frame, key: model.txXor),
  };

  static List<int> decode({
    required VehicleModel model,
    required List<int> frame,
    bool legacyFirmware = false,
  }) => model.family == VehicleFamily.n360
      ? legacyFirmware
            ? xor(frame: frame, key: raiderKey)
            : frame
      : xor(frame: frame, key: model.rxXor);
}
