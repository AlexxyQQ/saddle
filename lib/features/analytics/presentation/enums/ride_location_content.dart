import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/ride_location_state.dart';

extension RideLocationContent on RideLocationState {
  String? get label => switch (this) {
    RideLocationState.off => null,
    RideLocationState.acquiring =>
      LocaleKeys.features_analytics_locations_acquiring.tr(),
    RideLocationState.fixed =>
      LocaleKeys.features_analytics_locations_fixed.tr(),
    RideLocationState.lost => LocaleKeys.features_analytics_locations_lost.tr(),
    RideLocationState.denied =>
      LocaleKeys.features_analytics_locations_denied.tr(),
  };
}
