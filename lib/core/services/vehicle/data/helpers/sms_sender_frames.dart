import '../../domain/enums/vehicle_family.dart';
import '../../domain/enums/vehicle_model.dart';
import 'frame_builder.dart';
import 'frame_ids.dart';
import 'text_frames.dart';

abstract final class SmsSenderFrames {
  static const int repeatCount = 8;
  static const int _compactMax = 16;
  static const String _prefix = '+';

  static Duration repeatGap({required VehicleModel model}) =>
      Duration(milliseconds: model.family == VehicleFamily.n360 ? 50 : 100);

  static List<int>? encode({
    required VehicleModel model,
    required String sender,
  }) {
    if (!model.capabilities.smsSender) {
      return null;
    }
    final stripped = sender.startsWith(_prefix) ? sender.substring(1) : sender;
    final shown = TextFrames.displayText(value: stripped);
    final max = model.family == VehicleFamily.smartXonnect
        ? FrameBuilder.textMax
        : _compactMax;
    return FrameBuilder.frame(
      start: FrameIds.start,
      did: FrameIds.sms,
      payload: (shown.length > max ? shown.substring(0, max) : shown).codeUnits,
    );
  }
}
