import '../../domain/enums/vehicle_model.dart';
import 'frame_builder.dart';
import 'frame_ids.dart';

abstract final class TextFrames {
  static final RegExp _notDisplayable = RegExp('[^A-Za-z0-9 ]');
  static final RegExp _spaces = RegExp(' {2,}');

  static String displayText({required String value}) {
    final mapped = String.fromCharCodes(
      value.codeUnits.map((unit) => _isShown(unit) ? unit : 0x58),
    );
    return (mapped.length > FrameBuilder.textMax
            ? mapped.substring(0, FrameBuilder.textMax)
            : mapped)
        .trim();
  }

  static bool _isShown(int unit) =>
      unit == 0x20 ||
      unit >= 0x30 && unit <= 0x39 ||
      unit >= 0x41 && unit <= 0x5A ||
      unit >= 0x61 && unit <= 0x7A;

  static String plainText({required String value}) =>
      value.replaceAll(_notDisplayable, ' ').replaceAll(_spaces, ' ').trim();

  static List<int> text({required int did, required String value}) =>
      FrameBuilder.frame(
        start: FrameIds.start,
        did: did,
        payload: displayText(value: value).codeUnits,
      );

  static List<int> riderName({required String name}) =>
      text(did: FrameIds.riderName, value: name);

  static int lineOneWidth({VehicleModel model = VehicleModel.fallback}) =>
      model.family.prefixedLineOne
      ? FrameBuilder.textMax - 2
      : FrameBuilder.textMax;

  static List<int> lineOne({
    required String value,
    VehicleModel model = VehicleModel.fallback,
  }) => model.family.prefixedLineOne
      ? FrameBuilder.frame(
          start: FrameIds.start,
          did: FrameIds.lineOne,
          payload: [
            0,
            0,
            ...displayText(value: value).codeUnits,
          ],
        )
      : text(did: FrameIds.lineOne, value: value);

  static List<int> lineTwo({required String value}) =>
      text(did: FrameIds.lineTwo, value: value);
}
