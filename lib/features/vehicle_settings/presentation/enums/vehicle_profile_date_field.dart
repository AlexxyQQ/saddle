import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';

enum VehicleProfileDateField {
  purchaseDate(pastOnly: true),
  lastServiceDate(pastOnly: true),
  insuranceExpiry(pastOnly: false),
  pucExpiry(pastOnly: false);

  const VehicleProfileDateField({required this.pastOnly});

  final bool pastOnly;

  String get id => switch (this) {
    VehicleProfileDateField.purchaseDate => 'vehicle_profile_purchase_date',
    VehicleProfileDateField.lastServiceDate =>
      'vehicle_profile_last_service_date',
    VehicleProfileDateField.insuranceExpiry => 'vehicle_profile_insurance',
    VehicleProfileDateField.pucExpiry => 'vehicle_profile_puc',
  };

  String get label => switch (this) {
    VehicleProfileDateField.purchaseDate =>
      LocaleKeys.features_vehicleSettings_profile_fields_purchaseDate.tr(),
    VehicleProfileDateField.lastServiceDate =>
      LocaleKeys.features_vehicleSettings_profile_fields_lastServiceDate.tr(),
    VehicleProfileDateField.insuranceExpiry =>
      LocaleKeys.features_vehicleSettings_profile_fields_insurance.tr(),
    VehicleProfileDateField.pucExpiry =>
      LocaleKeys.features_vehicleSettings_profile_fields_puc.tr(),
  };

  DateTime? read({required VehicleProfile profile}) => switch (this) {
    VehicleProfileDateField.purchaseDate => profile.purchaseDate,
    VehicleProfileDateField.lastServiceDate => profile.lastServiceDate,
    VehicleProfileDateField.insuranceExpiry => profile.insuranceExpiry,
    VehicleProfileDateField.pucExpiry => profile.pucExpiry,
  };

  VehicleProfile write({
    required VehicleProfile profile,
    required DateTime? value,
  }) => switch (this) {
    VehicleProfileDateField.purchaseDate => profile.copyWith(
      purchaseDate: value,
    ),
    VehicleProfileDateField.lastServiceDate => profile.copyWith(
      lastServiceDate: value,
    ),
    VehicleProfileDateField.insuranceExpiry => profile.copyWith(
      insuranceExpiry: value,
    ),
    VehicleProfileDateField.pucExpiry => profile.copyWith(pucExpiry: value),
  };
}
