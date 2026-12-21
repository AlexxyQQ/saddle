import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../domain/enums/vehicle_search_phase.dart';

extension VehicleSearchPhaseContent on VehicleSearchPhase {
  String status({required String vehicle}) => switch (this) {
    VehicleSearchPhase.off => LocaleKeys.features_vehicleSearch_status_off.tr(),
    VehicleSearchPhase.idle =>
      LocaleKeys.features_vehicleSearch_status_idle.tr(),
    VehicleSearchPhase.paused =>
      LocaleKeys.features_vehicleSearch_status_paused.tr(),
    VehicleSearchPhase.searching =>
      LocaleKeys.features_vehicleSearch_status_searching.tr(args: [vehicle]),
    VehicleSearchPhase.connected =>
      LocaleKeys.features_vehicleSearch_status_connected.tr(args: [vehicle]),
  };
}
