import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

enum LocalBackupNotice {
  saved,
  exported,
  restored;

  String get message => switch (this) {
    LocalBackupNotice.saved => LocaleKeys.features_localBackup_saved.tr(),
    LocalBackupNotice.exported => LocaleKeys.features_localBackup_exported.tr(),
    LocalBackupNotice.restored => LocaleKeys.features_localBackup_restored.tr(),
  };
}
