import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/notification/data/helpers/notification_display_helper.dart';

void main() {
  group('notificationIdFor', () {
    test('is a stable FNV-1a hash of the message id', () {
      expect(
        NotificationDisplayHelper.notificationIdFor(
          message: const RemoteMessage(messageId: ''),
        ),
        0x811c9dc5 & 0x7fffffff,
      );
      expect(
        NotificationDisplayHelper.notificationIdFor(
          message: const RemoteMessage(messageId: 'a'),
        ),
        0xe40c292c & 0x7fffffff,
      );
    });

    test('is positive and the same for the same message id', () {
      const message = RemoteMessage(messageId: '0:1700000000000%abc');

      final first = NotificationDisplayHelper.notificationIdFor(
        message: message,
      );

      expect(first, isNonNegative);
      expect(
        NotificationDisplayHelper.notificationIdFor(message: message),
        first,
      );
    });
  });
}
