import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/vehicle_profile_field.dart';
import 'fuel_anchor.dart';
import 'vehicle_specs.dart';

part 'vehicle_profile.freezed.dart';

@freezed
abstract class VehicleProfile with _$VehicleProfile {
  const VehicleProfile._();

  const factory VehicleProfile({
    String? registration,
    DateTime? purchaseDate,
    int? purchaseOdometerKm,
    double? tankLitres,
    double? ratedKmpl,
    double? learnedKmpl,
    int? fuelAnchorOdometerTenths,
    double? fuelAnchorLitres,
    int? fullRangeKm,
    DateTime? lastServiceDate,
    int? lastServiceOdometerKm,
    int? serviceIntervalKm,
    int? serviceIntervalMonths,
    DateTime? insuranceExpiry,
    DateTime? pucExpiry,
    String? notes,
  }) = _VehicleProfile;

  FuelAnchor? get fuelAnchor {
    final odometer = fuelAnchorOdometerTenths;
    final litres = fuelAnchorLitres;
    return odometer == null || litres == null
        ? null
        : FuelAnchor(odometerTenths: odometer, litres: litres);
  }

  double? get efficiencyKmpl {
    final learned = learnedKmpl;
    if (learned != null && learned > 0) {
      return learned;
    }
    final rated = ratedKmpl;
    return rated != null && rated > 0 ? rated : null;
  }

  List<VehicleProfileField> missingEssentials({bool ev = false}) {
    final tank = tankLitres;
    final range = fullRangeKm;
    return [
      if (ev) ...[
        if (range == null || range <= 0) VehicleProfileField.fullRangeKm,
      ] else ...[
        if (tank == null || tank <= 0) VehicleProfileField.tankLitres,
        if (efficiencyKmpl == null) VehicleProfileField.efficiency,
      ],
    ];
  }

  bool isComplete({bool ev = false}) => missingEssentials(ev: ev).isEmpty;

  int? get nextServiceOdometerKm {
    final last = lastServiceOdometerKm;
    final every = serviceIntervalKm;
    return last == null || every == null ? null : last + every;
  }

  DateTime? get nextServiceDate {
    final last = lastServiceDate;
    final months = serviceIntervalMonths;
    if (last == null || months == null) {
      return null;
    }
    final total = last.month - 1 + months;
    final year = last.year + total ~/ 12;
    final month = total % 12 + 1;
    final lastDay = DateTime(year, month + 1, 0).day;
    final day = last.day < lastDay ? last.day : lastDay;
    return last.isUtc
        ? DateTime.utc(year, month, day)
        : DateTime(year, month, day);
  }

  VehicleProfile withDefaults({required VehicleSpecs specs}) => copyWith(
    tankLitres: tankLitres ?? specs.tankLitres,
    ratedKmpl: ratedKmpl ?? specs.typicalKmpl,
    fullRangeKm: fullRangeKm ?? specs.fullRangeKm,
    serviceIntervalKm: serviceIntervalKm ?? specs.serviceIntervalKm,
    serviceIntervalMonths: serviceIntervalMonths ?? specs.serviceIntervalMonths,
  );
}
