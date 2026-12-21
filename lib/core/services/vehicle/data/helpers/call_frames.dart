import 'frame_ids.dart';
import 'text_frames.dart';

abstract final class CallFrames {
  static const Duration repeat = Duration(milliseconds: 500);
  static const Duration activeRepeat = Duration(seconds: 1);
  static const Duration removalGrace = Duration(milliseconds: 1500);
  static const Duration maxRinging = Duration(seconds: 60);
  static const Duration dropGap = Duration(milliseconds: 100);
  static const String unknownCaller = 'Unknown';
  static const String outgoingCall = 'Outgoing call';
  static const String _countryCode = '+91';
  static final RegExp _formatMarks = RegExp(
    r'[\u00AD\u061C\u180E\u200B-\u200F\u202A-\u202E\u2060-\u2064\u2066-\u206F\uFEFF]',
  );
  static final RegExp _phoneNumber = RegExp(r'^[\d\s()+\-.]{3,}$');
  static final RegExp _notDigit = RegExp(r'\D');

  static String callerText({required String nameOrNumber}) {
    final value = nameOrNumber
        .replaceAll(_formatMarks, '')
        .replaceAll(_countryCode, '')
        .trim();
    return _phoneNumber.hasMatch(value)
        ? value.replaceAll(_notDigit, '')
        : value;
  }

  static String label({
    required String? name,
    required String? number,
    required String fallback,
  }) {
    for (final candidate in [name, number]) {
      final text = candidate == null ? '' : callerText(nameOrNumber: candidate);
      if (text.isNotEmpty) {
        return text;
      }
    }
    return fallback;
  }

  static int rank({required String? label}) {
    if (label == null) {
      return -1;
    }
    final text = callerText(nameOrNumber: label);
    if (text.isEmpty || text == unknownCaller || text == outgoingCall) {
      return 0;
    }
    return _phoneNumber.hasMatch(text) ? 1 : 2;
  }

  static List<int> caller({required String nameOrNumber}) => TextFrames.text(
    did: FrameIds.caller,
    value: callerText(nameOrNumber: nameOrNumber),
  );
}
