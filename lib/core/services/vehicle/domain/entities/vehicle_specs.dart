import 'package:freezed_annotation/freezed_annotation.dart';

import 'service_milestone.dart';

part 'vehicle_specs.freezed.dart';

@freezed
abstract class VehicleSpecs with _$VehicleSpecs {
  const VehicleSpecs._();

  const factory VehicleSpecs({
    required int serviceIntervalKm,
    required int serviceIntervalMonths,
    required List<ServiceMilestone> freeServices,
    double? tankLitres,
    double? typicalKmpl,
    int? fullRangeKm,
  }) = _VehicleSpecs;

  static const List<ServiceMilestone> scooterFreeServices = [
    ServiceMilestone(km: 1000, months: 1),
    ServiceMilestone(km: 4000, months: 4),
    ServiceMilestone(km: 7000, months: 7),
  ];

  static const List<ServiceMilestone> motorcycleFreeServices = [
    ServiceMilestone(km: 750, months: 1),
    ServiceMilestone(km: 4000, months: 4),
    ServiceMilestone(km: 8000, months: 8),
  ];

  static const VehicleSpecs ntorq = VehicleSpecs(
    tankLitres: 5.8,
    typicalKmpl: 42,
    serviceIntervalKm: 3000,
    serviceIntervalMonths: 6,
    freeServices: scooterFreeServices,
  );

  static const VehicleSpecs jupiter = VehicleSpecs(
    tankLitres: 5.1,
    typicalKmpl: 48,
    serviceIntervalKm: 3000,
    serviceIntervalMonths: 6,
    freeServices: scooterFreeServices,
  );

  static const VehicleSpecs zest = VehicleSpecs(
    tankLitres: 4.8,
    typicalKmpl: 46,
    serviceIntervalKm: 3000,
    serviceIntervalMonths: 6,
    freeServices: scooterFreeServices,
  );

  static const VehicleSpecs raider = VehicleSpecs(
    tankLitres: 10,
    typicalKmpl: 50,
    serviceIntervalKm: 3000,
    serviceIntervalMonths: 6,
    freeServices: motorcycleFreeServices,
  );

  static const VehicleSpecs apache = VehicleSpecs(
    tankLitres: 12,
    typicalKmpl: 40,
    serviceIntervalKm: 4000,
    serviceIntervalMonths: 6,
    freeServices: motorcycleFreeServices,
  );

  static const VehicleSpecs apache310 = VehicleSpecs(
    tankLitres: 11,
    typicalKmpl: 28,
    serviceIntervalKm: 5000,
    serviceIntervalMonths: 6,
    freeServices: motorcycleFreeServices,
  );

  static const VehicleSpecs ronin = VehicleSpecs(
    tankLitres: 14,
    typicalKmpl: 35,
    serviceIntervalKm: 4000,
    serviceIntervalMonths: 6,
    freeServices: motorcycleFreeServices,
  );

  static const VehicleSpecs iqube = VehicleSpecs(
    fullRangeKm: 75,
    serviceIntervalKm: 6000,
    serviceIntervalMonths: 6,
    freeServices: [
      ServiceMilestone(km: 1000, months: 1),
      ServiceMilestone(km: 6000, months: 6),
      ServiceMilestone(km: 12000, months: 12),
    ],
  );
}
