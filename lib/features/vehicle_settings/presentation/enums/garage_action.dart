import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';

enum GarageAction {
  details,
  rename,
  remove;

  String get label => switch (this) {
    GarageAction.details =>
      LocaleKeys.features_vehicleSettings_profile_title.tr(),
    GarageAction.rename =>
      LocaleKeys.features_vehicleSettings_garage_rename.tr(),
    GarageAction.remove =>
      LocaleKeys.features_vehicleSettings_garage_remove.tr(),
  };
}
