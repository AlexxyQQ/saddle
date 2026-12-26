import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/entities/crash_alert_status.dart';
import '../../domain/enums/crash_phase.dart';

extension CrashAlertStatusContent on CrashAlertStatus {
  String get resultTitle {
    if (isTest) {
      return LocaleKeys.features_crashAlert_result_testTitle.tr();
    }
    if (phase == CrashPhase.sending) {
      return LocaleKeys.features_crashAlert_result_sendingTitle.tr();
    }
    if (!messageMode.sendsByItself) {
      return LocaleKeys.features_crashAlert_result_composeTitle.tr();
    }
    if (deliveries.isEmpty) {
      return LocaleKeys.features_crashAlert_result_noContactsTitle.tr();
    }
    return hasFailures
        ? LocaleKeys.features_crashAlert_result_failedTitle.tr()
        : LocaleKeys.features_crashAlert_result_sentTitle.tr();
  }

  String get resultBody {
    if (isTest) {
      return LocaleKeys.features_crashAlert_result_testBody.tr();
    }
    if (phase == CrashPhase.sending) {
      return LocaleKeys.features_crashAlert_result_sendingBody.tr();
    }
    if (!messageMode.sendsByItself) {
      return composerFailed
          ? LocaleKeys.features_crashAlert_result_composeFailed.tr()
          : LocaleKeys.features_crashAlert_result_composeBody.tr();
    }
    if (deliveries.isEmpty) {
      return LocaleKeys.features_crashAlert_result_noContactsBody.tr();
    }
    return hasFailures
        ? LocaleKeys.features_crashAlert_result_failedBody.tr()
        : LocaleKeys.features_crashAlert_result_sentBody.tr();
  }
}
