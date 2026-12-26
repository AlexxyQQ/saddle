import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/presentation/design/tokens/tokens.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_warning.dart';

extension VehicleWarningContent on VehicleWarning {
  bool get isIndicator =>
      this == VehicleWarning.neutral || this == VehicleWarning.highBeam;

  String get label => switch (this) {
    VehicleWarning.sideStand =>
      LocaleKeys.features_vehicleStatus_health_warnings_sideStand.tr(),
    VehicleWarning.killSwitch =>
      LocaleKeys.features_vehicleStatus_health_warnings_killSwitch.tr(),
    VehicleWarning.neutral =>
      LocaleKeys.features_vehicleStatus_health_warnings_neutral.tr(),
    VehicleWarning.highBeam =>
      LocaleKeys.features_vehicleStatus_health_warnings_highBeam.tr(),
    VehicleWarning.engineLamp =>
      LocaleKeys.features_vehicleStatus_health_warnings_engineLamp.tr(),
    VehicleWarning.absLamp =>
      LocaleKeys.features_vehicleStatus_health_warnings_absLamp.tr(),
    VehicleWarning.lowFuel =>
      LocaleKeys.features_vehicleStatus_health_warnings_lowFuel.tr(),
  };

  String get spokenLabel => isIndicator
      ? LocaleKeys.features_vehicleStatus_health_indicatorPrefix.tr(
          args: [label],
        )
      : LocaleKeys.features_vehicleStatus_health_warningPrefix.tr(
          args: [label],
        );

  IconData get icon => switch (this) {
    VehicleWarning.sideStand => Icons.two_wheeler_rounded,
    VehicleWarning.killSwitch => Icons.power_settings_new_rounded,
    VehicleWarning.neutral => Icons.circle_outlined,
    VehicleWarning.highBeam => Icons.light_mode_outlined,
    VehicleWarning.engineLamp => Icons.engineering_outlined,
    VehicleWarning.absLamp => Icons.warning_amber_rounded,
    VehicleWarning.lowFuel => Icons.local_gas_station_outlined,
  };

  SaddleTone get tone => isIndicator ? SaddleTone.accent : SaddleTone.warning;
}
