import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

enum LocalBackupOperation {
  saving,
  exporting,
  restoring;

  String get label => switch (this) {
    LocalBackupOperation.saving => LocaleKeys.features_localBackup_saving.tr(),
    LocalBackupOperation.exporting =>
      LocaleKeys.features_localBackup_exporting.tr(),
    LocalBackupOperation.restoring =>
      LocaleKeys.features_localBackup_restoring.tr(),
  };
}
