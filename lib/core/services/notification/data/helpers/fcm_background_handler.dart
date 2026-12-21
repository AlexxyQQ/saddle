import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../../config/firebase/firebase_options.dart';
import '../../../firebase/firebase_setup.dart';
import '../../../logger/data/app_logger.dart';
import '../notification_preferences.dart';
import 'notification_display_helper.dart';

abstract final class FcmBackgroundHandler {
  @pragma('vm:entry-point')
  static Future<void> handle(RemoteMessage message) async {
    try {
      if (!await FirebaseSetup.initialize(
        options: () => DefaultFirebaseOptions.currentPlatform,
      )) {
        return;
      }

      final enabled =
          await SharedPreferencesAsync().getBool(
            NotificationPreferences.enabledKey,
          ) ??
          true;
      if (!enabled || message.notification != null) {
        return;
      }

      final display = NotificationDisplayHelper(
        awesome: AwesomeNotifications(),
        logger: AppLogger.service,
      );
      await display.initialize();
      await display.showRemoteMessage(message: message);
    } catch (e, s) {
      AppLogger.error(
        'Background message handling failed',
        error: e,
        stackTrace: s,
        name: 'FcmBackgroundHandler',
      );
    }
  }
}
