import 'package:easy_localization/easy_localization.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';

abstract final class VehicleProfileFormat {
  static String number({required num value}) =>
      value == value.roundToDouble() ? '${value.round()}' : '$value';

  static String numberOrEmpty({required num? value}) =>
      value == null ? '' : number(value: value);

  static String oneDecimal({required num value}) => value.toStringAsFixed(1);

  static double? parseDecimal({required String text}) {
    final value = double.tryParse(text.trim().replaceAll(',', '.'));
    return value != null && value.isFinite ? value : null;
  }

  static int? parseInt({required String text}) => int.tryParse(text.trim());

  static String date({required DateTime value}) =>
      DateFormat.yMMMd().format(value);

  static String? summary({
    required VehicleProfile profile,
    required VehicleModel? model,
  }) {
    final electric = model?.ev ?? false;
    final tank = profile.tankLitres;
    final efficiency = profile.efficiencyKmpl;
    final range = profile.fullRangeKm;
    final serviceKm = profile.nextServiceOdometerKm;
    final serviceDate = profile.nextServiceDate;
    final parts = [
      if (electric) ...[
        if (range != null)
          LocaleKeys.features_vehicleSettings_profile_summary_range.tr(
            args: [number(value: range)],
          ),
      ] else ...[
        if (tank != null)
          LocaleKeys.features_vehicleSettings_profile_units_litres.tr(
            args: [number(value: tank)],
          ),
        if (efficiency != null)
          LocaleKeys.features_vehicleSettings_profile_units_kmpl.tr(
            args: [number(value: efficiency)],
          ),
      ],
      if (serviceKm != null)
        LocaleKeys.features_vehicleSettings_profile_summary_serviceAt.tr(
          args: [NumberFormat.decimalPattern().format(serviceKm)],
        )
      else if (serviceDate != null)
        LocaleKeys.features_vehicleSettings_profile_summary_serviceBy.tr(
          args: [date(value: serviceDate)],
        ),
    ];
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
