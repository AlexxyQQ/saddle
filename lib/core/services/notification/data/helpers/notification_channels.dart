import 'dart:ui';

import 'package:awesome_notifications/awesome_notifications.dart';

abstract final class NotificationChannelConfig {
  static const String highImportanceKey = 'high_importance';
  static const String highImportanceName = 'Notifications';
  static const String highImportanceDescription =
      'Important notifications from the app.';

  static const Color accentColor = Color(0xFF9D50DD);
  static const Color ledColor = Color(0xFFFFFFFF);

  static List<NotificationChannel> get channels => [
    NotificationChannel(
      channelKey: highImportanceKey,
      channelName: highImportanceName,
      channelDescription: highImportanceDescription,
      defaultColor: accentColor,
      ledColor: ledColor,
      importance: NotificationImportance.High,
    ),
  ];
}
