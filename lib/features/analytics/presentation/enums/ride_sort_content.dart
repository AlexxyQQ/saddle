import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/ride_sort.dart';

extension RideSortContent on RideSort {
  String get label => switch (this) {
    RideSort.newest => LocaleKeys.features_analytics_sorts_newest.tr(),
    RideSort.oldest => LocaleKeys.features_analytics_sorts_oldest.tr(),
    RideSort.longest => LocaleKeys.features_analytics_sorts_longest.tr(),
    RideSort.fastest => LocaleKeys.features_analytics_sorts_fastest.tr(),
    RideSort.longestTime =>
      LocaleKeys.features_analytics_sorts_longestTime.tr(),
  };

  bool get groupsByDay => switch (this) {
    RideSort.newest || RideSort.oldest => true,
    RideSort.longest || RideSort.fastest || RideSort.longestTime => false,
  };
}
