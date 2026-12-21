import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_series.dart';

extension VehicleSeriesContent on VehicleSeries {
  String get title => switch (this) {
    VehicleSeries.ntorq =>
      LocaleKeys.features_vehicleSettings_series_ntorq.tr(),
    VehicleSeries.raider =>
      LocaleKeys.features_vehicleSettings_series_raider.tr(),
    VehicleSeries.ronin =>
      LocaleKeys.features_vehicleSettings_series_ronin.tr(),
    VehicleSeries.apache =>
      LocaleKeys.features_vehicleSettings_series_apache.tr(),
    VehicleSeries.jupiter =>
      LocaleKeys.features_vehicleSettings_series_jupiter.tr(),
    VehicleSeries.iqube =>
      LocaleKeys.features_vehicleSettings_series_iqube.tr(),
  };
}
