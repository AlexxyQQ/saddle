import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/ride_period.dart';

extension RidePeriodContent on RidePeriod {
  String get label => switch (this) {
    RidePeriod.today => LocaleKeys.features_analytics_periods_today.tr(),
    RidePeriod.week => LocaleKeys.features_analytics_periods_week.tr(),
    RidePeriod.month => LocaleKeys.features_analytics_periods_month.tr(),
    RidePeriod.year => LocaleKeys.features_analytics_periods_year.tr(),
    RidePeriod.all => LocaleKeys.features_analytics_periods_all.tr(),
  };
}
