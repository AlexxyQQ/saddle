import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/weather_kind.dart';

extension WeatherKindContent on WeatherKind {
  String get title => switch (this) {
    WeatherKind.clear => LocaleKeys.features_dashboard_weather_kinds_clear.tr(),
    WeatherKind.clearNight =>
      LocaleKeys.features_dashboard_weather_kinds_clearNight.tr(),
    WeatherKind.cloudy =>
      LocaleKeys.features_dashboard_weather_kinds_cloudy.tr(),
    WeatherKind.fog => LocaleKeys.features_dashboard_weather_kinds_fog.tr(),
    WeatherKind.rain => LocaleKeys.features_dashboard_weather_kinds_rain.tr(),
    WeatherKind.snow => LocaleKeys.features_dashboard_weather_kinds_snow.tr(),
    WeatherKind.thunderstorm =>
      LocaleKeys.features_dashboard_weather_kinds_thunderstorm.tr(),
    WeatherKind.hail => LocaleKeys.features_dashboard_weather_kinds_hail.tr(),
  };

  IconData get icon => switch (this) {
    WeatherKind.clear => Icons.wb_sunny_outlined,
    WeatherKind.clearNight => Icons.nightlight_outlined,
    WeatherKind.cloudy => Icons.cloud_outlined,
    WeatherKind.fog => Icons.foggy,
    WeatherKind.rain => Icons.water_drop_outlined,
    WeatherKind.snow => Icons.ac_unit,
    WeatherKind.thunderstorm => Icons.thunderstorm_outlined,
    WeatherKind.hail => Icons.grain,
  };
}
