import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../permission/domain/enums/app_permission.dart';

extension ClusterPermissionContent on AppPermission {
  String get dockIdentifier => 'onboarding_permission_$name';

  String get hotspotIdentifier => 'onboarding_permission_hotspot_$name';

  IconData get clusterIcon => switch (this) {
    AppPermission.bluetooth => Icons.bluetooth,
    AppPermission.location => Icons.location_on,
    AppPermission.background => Icons.autorenew,
    AppPermission.sms => Icons.mail,
    AppPermission.notification => Icons.notifications,
    AppPermission.phone => Icons.call,
    AppPermission.callLog => Icons.history,
    AppPermission.notificationListener => Icons.assistant_navigation,
    AppPermission.contacts => Icons.circle,
  };

  String get clusterName => switch (this) {
    AppPermission.bluetooth =>
      LocaleKeys.features_onboarding_permissions_name_bluetooth.tr(),
    AppPermission.location =>
      LocaleKeys.features_onboarding_permissions_name_location.tr(),
    AppPermission.background =>
      LocaleKeys.features_onboarding_permissions_name_background.tr(),
    AppPermission.sms =>
      LocaleKeys.features_onboarding_permissions_name_sms.tr(),
    AppPermission.notification =>
      LocaleKeys.features_onboarding_permissions_name_notification.tr(),
    AppPermission.phone =>
      LocaleKeys.features_onboarding_permissions_name_phone.tr(),
    AppPermission.callLog =>
      LocaleKeys.features_onboarding_permissions_name_callLog.tr(),
    AppPermission.contacts =>
      LocaleKeys.features_permission_contacts_title.tr(),
    AppPermission.notificationListener =>
      LocaleKeys.features_permission_notificationListener_title.tr(),
  };
}
