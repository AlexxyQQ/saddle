import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/display_pin.dart';

extension DisplayPinContent on DisplayPin {
  String get label => switch (this) {
    DisplayPin.off =>
      LocaleKeys.features_vehicleSettings_pinned_options_off.tr(),
    DisplayPin.range =>
      LocaleKeys.features_vehicleSettings_pinned_options_range.tr(),
    DisplayPin.clock =>
      LocaleKeys.features_vehicleSettings_pinned_options_clock.tr(),
    DisplayPin.trip =>
      LocaleKeys.features_vehicleSettings_pinned_options_trip.tr(),
    DisplayPin.odometer =>
      LocaleKeys.features_vehicleSettings_pinned_options_odometer.tr(),
    DisplayPin.weather =>
      LocaleKeys.features_vehicleSettings_pinned_options_weather.tr(),
    DisplayPin.music =>
      LocaleKeys.features_vehicleSettings_pinned_options_music.tr(),
  };
}
