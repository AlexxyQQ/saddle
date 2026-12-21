import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../domain/enums/app_permission.dart';

extension PermissionContent on AppPermission {
  IconData get icon => switch (this) {
    AppPermission.notification => Icons.notifications_active_outlined,
    AppPermission.location => Icons.location_on_outlined,
    AppPermission.contacts => Icons.contacts_outlined,
    AppPermission.bluetooth => Icons.bluetooth,
    AppPermission.phone => Icons.phone_outlined,
    AppPermission.sms => Icons.sms_outlined,
    AppPermission.callLog => Icons.history,
    AppPermission.background => Icons.battery_saver_outlined,
    AppPermission.notificationListener => Icons.assistant_navigation,
  };

  String get titleKey => 'features.permission.$name.title';
  String get title => titleKey.tr();
  String get messageKey => 'features.permission.$name.message';

  String get reAskTitleKey => 'features.permission.$name.reAskTitle';
  String get reAskMessageKey => 'features.permission.$name.reAskMessage';
}
