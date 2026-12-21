import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

enum DriveBackupNotice {
  saved,
  restored;

  String get message => switch (this) {
    DriveBackupNotice.saved => LocaleKeys.features_driveBackup_saved.tr(),
    DriveBackupNotice.restored => LocaleKeys.features_driveBackup_restored.tr(),
  };
}
