import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/presentation/design/tokens/tokens.dart';
import '../../domain/enums/service_status.dart';

extension ServiceStatusContent on ServiceStatus {
  String get label => switch (this) {
    ServiceStatus.done => LocaleKeys.features_care_guide_status_done.tr(),
    ServiceStatus.overdue => LocaleKeys.features_care_guide_status_overdue.tr(),
    ServiceStatus.soon => LocaleKeys.features_care_guide_status_soon.tr(),
    ServiceStatus.upcoming =>
      LocaleKeys.features_care_guide_status_upcoming.tr(),
  };

  SaddleTone get tone => switch (this) {
    ServiceStatus.done => SaddleTone.success,
    ServiceStatus.overdue => SaddleTone.danger,
    ServiceStatus.soon => SaddleTone.warning,
    ServiceStatus.upcoming => SaddleTone.accent,
  };

  IconData get icon => switch (this) {
    ServiceStatus.done => Icons.check_circle_rounded,
    ServiceStatus.overdue => Icons.error_rounded,
    ServiceStatus.soon => Icons.schedule_rounded,
    ServiceStatus.upcoming => Icons.radio_button_unchecked_rounded,
  };
}
