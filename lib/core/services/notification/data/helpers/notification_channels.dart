import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart';

abstract final class NotificationChannelConfig {
  static const String highImportanceKey = 'high_importance';
  static const String highImportanceName = 'Notifications';
  static const String highImportanceDescription =
      'Important notifications from the app.';

  static const Color accentColor = Color(0xFF9D50DD);

  static List<NotificationChannel> get channels => [
    NotificationChannel(
      channelKey: highImportanceKey,
      channelName: highImportanceName,
      channelDescription: highImportanceDescription,
      defaultColor: accentColor,
      ledColor: Colors.white,
      importance: NotificationImportance.High,
    ),
  ];
}
