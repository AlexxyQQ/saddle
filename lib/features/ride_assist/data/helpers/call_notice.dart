abstract final class CallNotice {
  static const int _incoming = 1;
  static const int _fullScreenDenied = 0x4000;

  static bool isRinging({
    required int callType,
    required bool fullScreen,
    required int flags,
  }) => callType > 0
      ? callType == _incoming
      : fullScreen || flags & _fullScreenDenied != 0;

  static String? callerName({
    required String? title,
    required String? person,
    required String? text,
  }) {
    for (final candidate in [title, person, text]) {
      if (candidate != null && candidate.trim().isNotEmpty) {
        return candidate;
      }
    }
    return null;
  }
}
