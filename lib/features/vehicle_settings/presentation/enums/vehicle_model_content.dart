import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';

extension VehicleModelContent on VehicleModel {
  String get title => switch (this) {
    VehicleModel.ntorqSmartXonnect =>
      LocaleKeys.features_vehicleSettings_models_ntorqSmartXonnect.tr(),
    VehicleModel.ntorqU716 =>
      LocaleKeys.features_vehicleSettings_models_ntorqU716.tr(),
    VehicleModel.ntorqU577Base =>
      LocaleKeys.features_vehicleSettings_models_ntorqU577Base.tr(),
    VehicleModel.ntorqU577Premium =>
      LocaleKeys.features_vehicleSettings_models_ntorqU577Premium.tr(),
    VehicleModel.ntorqU812 =>
      LocaleKeys.features_vehicleSettings_models_ntorqU812.tr(),
    VehicleModel.ntorqN251 =>
      LocaleKeys.features_vehicleSettings_models_ntorqN251.tr(),
    VehicleModel.ntorqU458 =>
      LocaleKeys.features_vehicleSettings_models_ntorqU458.tr(),
    VehicleModel.ntorqU377 =>
      LocaleKeys.features_vehicleSettings_models_ntorqU377.tr(),
    VehicleModel.raider =>
      LocaleKeys.features_vehicleSettings_models_raider.tr(),
    VehicleModel.apacheRr310 =>
      LocaleKeys.features_vehicleSettings_models_apacheRr310.tr(),
    VehicleModel.apacheRtr310 =>
      LocaleKeys.features_vehicleSettings_models_apacheRtr310.tr(),
    VehicleModel.apacheU449 =>
      LocaleKeys.features_vehicleSettings_models_apacheU449.tr(),
    VehicleModel.apacheU469 =>
      LocaleKeys.features_vehicleSettings_models_apacheU469.tr(),
    VehicleModel.apacheU796 =>
      LocaleKeys.features_vehicleSettings_models_apacheU796.tr(),
    VehicleModel.apacheU797 =>
      LocaleKeys.features_vehicleSettings_models_apacheU797.tr(),
    VehicleModel.apacheN597 =>
      LocaleKeys.features_vehicleSettings_models_apacheN597.tr(),
    VehicleModel.ronin => LocaleKeys.features_vehicleSettings_models_ronin.tr(),
    VehicleModel.jupiterU279 =>
      LocaleKeys.features_vehicleSettings_models_jupiterU279.tr(),
    VehicleModel.jupiterU566 =>
      LocaleKeys.features_vehicleSettings_models_jupiterU566.tr(),
    VehicleModel.jupiterU745 =>
      LocaleKeys.features_vehicleSettings_models_jupiterU745.tr(),
    VehicleModel.zestU714 =>
      LocaleKeys.features_vehicleSettings_models_zestU714.tr(),
    VehicleModel.jupiterU408 =>
      LocaleKeys.features_vehicleSettings_models_jupiterU408.tr(),
    VehicleModel.jupiterU532 =>
      LocaleKeys.features_vehicleSettings_models_jupiterU532.tr(),
    VehicleModel.iqubeU347 =>
      LocaleKeys.features_vehicleSettings_models_iqubeU347.tr(),
    VehicleModel.iqubeU829 =>
      LocaleKeys.features_vehicleSettings_models_iqubeU829.tr(),
    VehicleModel.iqubeU546 =>
      LocaleKeys.features_vehicleSettings_models_iqubeU546.tr(),
    VehicleModel.iqubeU467 =>
      LocaleKeys.features_vehicleSettings_models_iqubeU467.tr(),
    VehicleModel.iqubeU467Plus =>
      LocaleKeys.features_vehicleSettings_models_iqubeU467Plus.tr(),
  };
}
