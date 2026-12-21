import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

enum DriveBackupOperation {
  connecting,
  backingUp,
  restoring,
  disconnecting;

  String get label => switch (this) {
    DriveBackupOperation.connecting =>
      LocaleKeys.features_driveBackup_connecting.tr(),
    DriveBackupOperation.backingUp =>
      LocaleKeys.features_driveBackup_backingUp.tr(),
    DriveBackupOperation.restoring =>
      LocaleKeys.features_driveBackup_restoring.tr(),
    DriveBackupOperation.disconnecting =>
      LocaleKeys.features_driveBackup_disconnecting.tr(),
  };
}
