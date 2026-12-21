import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/presentation/design/tokens/tokens.dart';
import '../../domain/enums/care_urgency.dart';

extension CareUrgencyContent on CareUrgency {
  String get label => switch (this) {
    CareUrgency.ok => LocaleKeys.features_care_status_ok.tr(),
    CareUrgency.soon => LocaleKeys.features_care_status_soon.tr(),
    CareUrgency.overdue => LocaleKeys.features_care_status_overdue.tr(),
    CareUrgency.unknown => LocaleKeys.features_care_status_unknown.tr(),
  };

  SaddleTone get tone => switch (this) {
    CareUrgency.ok => SaddleTone.success,
    CareUrgency.soon => SaddleTone.warning,
    CareUrgency.overdue => SaddleTone.danger,
    CareUrgency.unknown => SaddleTone.neutral,
  };
}
