import 'package:easy_localization/easy_localization.dart';

import '../error/failure.dart';

extension FailureText on Failure {
  static const int _maxServerMessageLength = 200;

  String get displayText {
    final message = serverMessage?.trim();
    if (message == null || message.isEmpty) {
      return messageKey.tr();
    }
    return message.length <= _maxServerMessageLength
        ? message
        : '${message.substring(0, _maxServerMessageLength)}…';
  }
}
