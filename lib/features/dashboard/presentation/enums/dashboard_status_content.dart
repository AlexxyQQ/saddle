import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';

extension DashboardStatusContent on VehicleLinkStatus {
  bool get connected => this == VehicleLinkStatus.connected;
  String get label => switch (this) {
    VehicleLinkStatus.connected => LocaleKeys.features_dashboard_connected.tr(),
    VehicleLinkStatus.connecting =>
      LocaleKeys.features_dashboard_connecting.tr(),
    VehicleLinkStatus.disconnected =>
      LocaleKeys.features_dashboard_disconnected.tr(),
  };
  String get action => switch (this) {
    VehicleLinkStatus.connected =>
      LocaleKeys.features_dashboard_disconnect.tr(),
    VehicleLinkStatus.connecting => LocaleKeys.features_dashboard_cancel.tr(),
    VehicleLinkStatus.disconnected =>
      LocaleKeys.features_dashboard_connect.tr(),
  };
  IconData get icon => switch (this) {
    VehicleLinkStatus.connected => Icons.power_settings_new,
    VehicleLinkStatus.connecting => Icons.close,
    VehicleLinkStatus.disconnected => Icons.bluetooth_searching,
  };
}
