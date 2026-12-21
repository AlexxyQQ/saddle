import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/distance_source.dart';

extension DistanceSourceContent on DistanceSource {
  String get label => switch (this) {
    DistanceSource.gps => LocaleKeys.features_analytics_sources_gps.tr(),
    DistanceSource.maps => LocaleKeys.features_analytics_sources_maps.tr(),
    DistanceSource.odometer =>
      LocaleKeys.features_analytics_sources_odometer.tr(),
    DistanceSource.speed => LocaleKeys.features_analytics_sources_speed.tr(),
  };
}
