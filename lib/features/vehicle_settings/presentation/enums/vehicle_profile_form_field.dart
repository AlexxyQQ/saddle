import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_specs.dart';
import '../formatters/vehicle_profile_format.dart';

enum VehicleProfileFormField {
  registration(maxLength: 15),
  purchaseOdometer(min: 0, max: 999999),
  tank(min: 1, max: 30, decimal: true),
  kmpl(min: 5, max: 150, decimal: true),
  fullRange(min: 10, max: 500),
  serviceKm(min: 500, max: 20000),
  serviceMonths(min: 1, max: 24),
  lastServiceOdometer(min: 0, max: 999999),
  notes(maxLength: 500);

  const VehicleProfileFormField({
    this.min,
    this.max,
    this.decimal = false,
    this.maxLength,
  });

  final num? min;
  final num? max;
  final bool decimal;
  final int? maxLength;

  bool get numeric => min != null && max != null;

  String get id => switch (this) {
    VehicleProfileFormField.registration => 'vehicle_profile_registration',
    VehicleProfileFormField.purchaseOdometer =>
      'vehicle_profile_purchase_odometer',
    VehicleProfileFormField.tank => 'vehicle_profile_tank',
    VehicleProfileFormField.kmpl => 'vehicle_profile_kmpl',
    VehicleProfileFormField.fullRange => 'vehicle_profile_full_range',
    VehicleProfileFormField.serviceKm => 'vehicle_profile_service_km',
    VehicleProfileFormField.serviceMonths => 'vehicle_profile_service_months',
    VehicleProfileFormField.lastServiceOdometer =>
      'vehicle_profile_last_service_odometer',
    VehicleProfileFormField.notes => 'vehicle_profile_notes',
  };

  String get label => switch (this) {
    VehicleProfileFormField.registration =>
      LocaleKeys.features_vehicleSettings_profile_fields_registration.tr(),
    VehicleProfileFormField.purchaseOdometer =>
      LocaleKeys.features_vehicleSettings_profile_fields_purchaseOdometer.tr(),
    VehicleProfileFormField.tank =>
      LocaleKeys.features_vehicleSettings_profile_fields_tank.tr(),
    VehicleProfileFormField.kmpl =>
      LocaleKeys.features_vehicleSettings_profile_fields_kmpl.tr(),
    VehicleProfileFormField.fullRange =>
      LocaleKeys.features_vehicleSettings_profile_fields_fullRange.tr(),
    VehicleProfileFormField.serviceKm =>
      LocaleKeys.features_vehicleSettings_profile_fields_serviceKm.tr(),
    VehicleProfileFormField.serviceMonths =>
      LocaleKeys.features_vehicleSettings_profile_fields_serviceMonths.tr(),
    VehicleProfileFormField.lastServiceOdometer =>
      LocaleKeys.features_vehicleSettings_profile_fields_lastServiceOdometer
          .tr(),
    VehicleProfileFormField.notes =>
      LocaleKeys.features_vehicleSettings_profile_fields_notes.tr(),
  };

  String withUnit({required String value}) => switch (this) {
    VehicleProfileFormField.tank =>
      LocaleKeys.features_vehicleSettings_profile_units_litres.tr(
        args: [value],
      ),
    VehicleProfileFormField.kmpl =>
      LocaleKeys.features_vehicleSettings_profile_units_kmpl.tr(args: [value]),
    VehicleProfileFormField.fullRange || VehicleProfileFormField.serviceKm =>
      LocaleKeys.features_vehicleSettings_profile_units_km.tr(args: [value]),
    VehicleProfileFormField.serviceMonths =>
      LocaleKeys.features_vehicleSettings_profile_units_months.tr(
        args: [value],
      ),
    _ => value,
  };

  num? typical({required VehicleSpecs specs}) => switch (this) {
    VehicleProfileFormField.tank => specs.tankLitres,
    VehicleProfileFormField.kmpl => specs.typicalKmpl,
    VehicleProfileFormField.fullRange => specs.fullRangeKm,
    VehicleProfileFormField.serviceKm => specs.serviceIntervalKm,
    VehicleProfileFormField.serviceMonths => specs.serviceIntervalMonths,
    _ => null,
  };

  String read({required VehicleProfile profile}) => switch (this) {
    VehicleProfileFormField.registration => profile.registration ?? '',
    VehicleProfileFormField.purchaseOdometer =>
      VehicleProfileFormat.numberOrEmpty(value: profile.purchaseOdometerKm),
    VehicleProfileFormField.tank => VehicleProfileFormat.numberOrEmpty(
      value: profile.tankLitres,
    ),
    VehicleProfileFormField.kmpl => VehicleProfileFormat.numberOrEmpty(
      value: profile.ratedKmpl,
    ),
    VehicleProfileFormField.fullRange => VehicleProfileFormat.numberOrEmpty(
      value: profile.fullRangeKm,
    ),
    VehicleProfileFormField.serviceKm => VehicleProfileFormat.numberOrEmpty(
      value: profile.serviceIntervalKm,
    ),
    VehicleProfileFormField.serviceMonths => VehicleProfileFormat.numberOrEmpty(
      value: profile.serviceIntervalMonths,
    ),
    VehicleProfileFormField.lastServiceOdometer =>
      VehicleProfileFormat.numberOrEmpty(value: profile.lastServiceOdometerKm),
    VehicleProfileFormField.notes => profile.notes ?? '',
  };

  VehicleProfile write({
    required VehicleProfile profile,
    required String text,
  }) {
    final value = text.trim();
    final decimalValue = VehicleProfileFormat.parseDecimal(text: value);
    final intValue = VehicleProfileFormat.parseInt(text: value);
    return switch (this) {
      VehicleProfileFormField.registration => profile.copyWith(
        registration: value.isEmpty ? null : value.toUpperCase(),
      ),
      VehicleProfileFormField.purchaseOdometer => profile.copyWith(
        purchaseOdometerKm: intValue,
      ),
      VehicleProfileFormField.tank => profile.copyWith(
        tankLitres: decimalValue,
      ),
      VehicleProfileFormField.kmpl => profile.copyWith(ratedKmpl: decimalValue),
      VehicleProfileFormField.fullRange => profile.copyWith(
        fullRangeKm: intValue,
      ),
      VehicleProfileFormField.serviceKm => profile.copyWith(
        serviceIntervalKm: intValue,
      ),
      VehicleProfileFormField.serviceMonths => profile.copyWith(
        serviceIntervalMonths: intValue,
      ),
      VehicleProfileFormField.lastServiceOdometer => profile.copyWith(
        lastServiceOdometerKm: intValue,
      ),
      VehicleProfileFormField.notes => profile.copyWith(
        notes: value.isEmpty ? null : value,
      ),
    };
  }

  String? error({required String text}) {
    final lower = min;
    final upper = max;
    final value = text.trim();
    if (lower == null || upper == null || value.isEmpty) {
      return null;
    }
    final parsed = decimal
        ? VehicleProfileFormat.parseDecimal(text: value)
        : VehicleProfileFormat.parseInt(text: value);
    if (parsed == null) {
      return LocaleKeys.features_vehicleSettings_profile_errors_number.tr();
    }
    if (parsed < lower || parsed > upper) {
      return LocaleKeys.features_vehicleSettings_profile_errors_range.tr(
        args: [
          VehicleProfileFormat.number(value: lower),
          VehicleProfileFormat.number(value: upper),
        ],
      );
    }
    return null;
  }
}
