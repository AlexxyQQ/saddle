import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/service_work.dart';

extension ServiceWorkContent on ServiceWork {
  String get title => switch (this) {
    ServiceWork.engineOilChange =>
      LocaleKeys.features_care_guide_work_engineOilChange.tr(),
    ServiceWork.oilFilterClean =>
      LocaleKeys.features_care_guide_work_oilFilterClean.tr(),
    ServiceWork.gearOilChange =>
      LocaleKeys.features_care_guide_work_gearOilChange.tr(),
    ServiceWork.airFilterClean =>
      LocaleKeys.features_care_guide_work_airFilterClean.tr(),
    ServiceWork.airFilterReplace =>
      LocaleKeys.features_care_guide_work_airFilterReplace.tr(),
    ServiceWork.sparkPlugCheck =>
      LocaleKeys.features_care_guide_work_sparkPlugCheck.tr(),
    ServiceWork.sparkPlugReplace =>
      LocaleKeys.features_care_guide_work_sparkPlugReplace.tr(),
    ServiceWork.cvtInspection =>
      LocaleKeys.features_care_guide_work_cvtInspection.tr(),
    ServiceWork.chainCare => LocaleKeys.features_care_guide_work_chainCare.tr(),
    ServiceWork.brakeCheck =>
      LocaleKeys.features_care_guide_work_brakeCheck.tr(),
    ServiceWork.tyreCheck => LocaleKeys.features_care_guide_work_tyreCheck.tr(),
    ServiceWork.batteryCheck =>
      LocaleKeys.features_care_guide_work_batteryCheck.tr(),
    ServiceWork.lightsCheck =>
      LocaleKeys.features_care_guide_work_lightsCheck.tr(),
    ServiceWork.fuelSystemClean =>
      LocaleKeys.features_care_guide_work_fuelSystemClean.tr(),
    ServiceWork.evBatteryHealth =>
      LocaleKeys.features_care_guide_work_evBatteryHealth.tr(),
    ServiceWork.evSoftware =>
      LocaleKeys.features_care_guide_work_evSoftware.tr(),
  };

  IconData get icon => switch (this) {
    ServiceWork.engineOilChange => Icons.oil_barrel_outlined,
    ServiceWork.oilFilterClean => Icons.filter_alt_outlined,
    ServiceWork.gearOilChange => Icons.settings_outlined,
    ServiceWork.airFilterClean || ServiceWork.airFilterReplace => Icons.air,
    ServiceWork.sparkPlugCheck ||
    ServiceWork.sparkPlugReplace => Icons.bolt_outlined,
    ServiceWork.cvtInspection => Icons.donut_large_outlined,
    ServiceWork.chainCare => Icons.link,
    ServiceWork.brakeCheck => Icons.album_outlined,
    ServiceWork.tyreCheck => Icons.tire_repair_outlined,
    ServiceWork.batteryCheck => Icons.battery_charging_full_outlined,
    ServiceWork.lightsCheck => Icons.lightbulb_outline,
    ServiceWork.fuelSystemClean => Icons.local_gas_station_outlined,
    ServiceWork.evBatteryHealth => Icons.battery_std_outlined,
    ServiceWork.evSoftware => Icons.system_update_alt_outlined,
  };
}
