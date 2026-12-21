import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/caller_sharing_status.dart';

extension CallerSharingStatusContent on CallerSharingStatus {
  String get hint => switch (this) {
    CallerSharingStatus.off => LocaleKeys.features_callerSharing_off.tr(),
    CallerSharingStatus.waiting =>
      LocaleKeys.features_callerSharing_waiting.tr(),
    CallerSharingStatus.needsAccess =>
      LocaleKeys.features_callerSharing_needsAccess.tr(),
    CallerSharingStatus.active => LocaleKeys.features_callerSharing_active.tr(),
  };
}
