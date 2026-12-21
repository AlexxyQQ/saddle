import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/range_source.dart';

extension RangeSourceContent on RangeSource {
  String get caption => switch (this) {
    RangeSource.cluster =>
      LocaleKeys.features_dashboard_range_source_cluster.tr(),
    RangeSource.fuelLog =>
      LocaleKeys.features_dashboard_range_source_fuelLog.tr(),
    RangeSource.clusterEconomy =>
      LocaleKeys.features_dashboard_range_source_clusterEconomy.tr(),
    RangeSource.profile =>
      LocaleKeys.features_dashboard_range_source_profile.tr(),
  };
}
