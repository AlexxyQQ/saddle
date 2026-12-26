import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/presentation/design/design.dart';
import '../../domain/enums/sms_delivery_status.dart';

extension SmsDeliveryStatusContent on SmsDeliveryStatus {
  String get label => switch (this) {
    SmsDeliveryStatus.pending =>
      LocaleKeys.features_crashAlert_delivery_pending.tr(),
    SmsDeliveryStatus.sent => LocaleKeys.features_crashAlert_delivery_sent.tr(),
    SmsDeliveryStatus.permissionDenied =>
      LocaleKeys.features_crashAlert_delivery_permissionDenied.tr(),
    SmsDeliveryStatus.noSim =>
      LocaleKeys.features_crashAlert_delivery_noSim.tr(),
    SmsDeliveryStatus.noService =>
      LocaleKeys.features_crashAlert_delivery_noService.tr(),
    SmsDeliveryStatus.failed =>
      LocaleKeys.features_crashAlert_delivery_failed.tr(),
  };

  IconData get icon => switch (this) {
    SmsDeliveryStatus.pending => Icons.schedule_rounded,
    SmsDeliveryStatus.sent => Icons.check_circle_outline_rounded,
    _ => Icons.error_outline_rounded,
  };

  SaddleTone get tone => switch (this) {
    SmsDeliveryStatus.pending => SaddleTone.neutral,
    SmsDeliveryStatus.sent => SaddleTone.success,
    _ => SaddleTone.danger,
  };
}
