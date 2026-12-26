import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/presentation/design/design.dart';
import '../../domain/enums/guidance_status.dart';

extension GuidanceStatusContent on GuidanceStatus {
  String get label => switch (this) {
    GuidanceStatus.idle || GuidanceStatus.guiding =>
      LocaleKeys.features_navigation_guidance_guiding.tr(),
    GuidanceStatus.acquiring =>
      LocaleKeys.features_navigation_guidance_acquiring.tr(),
    GuidanceStatus.rerouting =>
      LocaleKeys.features_navigation_guidance_rerouting.tr(),
    GuidanceStatus.noData =>
      LocaleKeys.features_navigation_guidance_noData.tr(),
    GuidanceStatus.gpsLost =>
      LocaleKeys.features_navigation_guidance_gpsLost.tr(),
    GuidanceStatus.arrived =>
      LocaleKeys.features_navigation_guidance_arrived.tr(),
  };

  IconData get icon => switch (this) {
    GuidanceStatus.idle || GuidanceStatus.guiding => Icons.navigation_rounded,
    GuidanceStatus.acquiring => Icons.my_location_rounded,
    GuidanceStatus.rerouting => Icons.alt_route_rounded,
    GuidanceStatus.noData => Icons.cloud_off_rounded,
    GuidanceStatus.gpsLost => Icons.location_disabled_rounded,
    GuidanceStatus.arrived => Icons.flag_rounded,
  };

  SaddleTone get tone => switch (this) {
    GuidanceStatus.noData || GuidanceStatus.gpsLost => SaddleTone.warning,
    GuidanceStatus.arrived => SaddleTone.success,
    _ => SaddleTone.neutral,
  };
}
