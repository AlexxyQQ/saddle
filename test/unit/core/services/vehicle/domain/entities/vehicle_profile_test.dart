import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_specs.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_profile_field.dart';

void main() {
  test('learned mileage wins over the rated mileage', () {
    const profile = VehicleProfile(ratedKmpl: 40, learnedKmpl: 45);
    expect(profile.efficiencyKmpl, 45);
    expect(profile.copyWith(learnedKmpl: null).efficiencyKmpl, 40);
    expect(const VehicleProfile().efficiencyKmpl, isNull);
    expect(const VehicleProfile(learnedKmpl: 0).efficiencyKmpl, isNull);
  });

  group('essentials', () {
    test('a blank fuel profile misses the tank and the mileage', () {
      const profile = VehicleProfile();
      expect(profile.missingEssentials(), [
        VehicleProfileField.tankLitres,
        VehicleProfileField.efficiency,
      ]);
      expect(profile.isComplete(), isFalse);
    });

    test('a tank and a mileage complete a fuel profile', () {
      const profile = VehicleProfile(tankLitres: 5.8, ratedKmpl: 40);
      expect(profile.missingEssentials(), isEmpty);
      expect(profile.isComplete(), isTrue);
    });

    test('an electric profile needs the full charge range', () {
      expect(const VehicleProfile().missingEssentials(ev: true), [
        VehicleProfileField.fullRangeKm,
      ]);
      expect(
        const VehicleProfile(fullRangeKm: 80).isComplete(ev: true),
        isTrue,
      );
    });
  });

  group('next service', () {
    test('needs both the last service and the interval', () {
      expect(const VehicleProfile().nextServiceOdometerKm, isNull);
      expect(const VehicleProfile().nextServiceDate, isNull);
      expect(
        const VehicleProfile(lastServiceOdometerKm: 3000).nextServiceOdometerKm,
        isNull,
      );
    });

    test('adds the interval to the last odometer', () {
      const profile = VehicleProfile(
        lastServiceOdometerKm: 3200,
        serviceIntervalKm: 3000,
      );
      expect(profile.nextServiceOdometerKm, 6200);
    });

    test('adds months across a year end', () {
      final profile = VehicleProfile(
        lastServiceDate: DateTime(2026, 11, 15),
        serviceIntervalMonths: 6,
      );
      expect(profile.nextServiceDate, DateTime(2027, 5, 15));
    });

    test('clamps to the last day of a shorter month', () {
      final profile = VehicleProfile(
        lastServiceDate: DateTime(2026, 8, 31),
        serviceIntervalMonths: 6,
      );
      expect(profile.nextServiceDate, DateTime(2027, 2, 28));
    });
  });

  group('defaults', () {
    test('fill only the blanks from the model', () {
      final profile = const VehicleProfile(
        tankLitres: 6,
      ).withDefaults(specs: VehicleModel.ntorqU716.specs);
      expect(profile.tankLitres, 6);
      expect(profile.ratedKmpl, VehicleSpecs.ntorq.typicalKmpl);
      expect(profile.serviceIntervalKm, VehicleSpecs.ntorq.serviceIntervalKm);
      expect(profile.fullRangeKm, isNull);
      expect(profile.learnedKmpl, isNull);
    });

    test('an electric model fills the full range', () {
      final profile = const VehicleProfile().withDefaults(
        specs: VehicleModel.iqubeU829.specs,
      );
      expect(profile.fullRangeKm, VehicleSpecs.iqube.fullRangeKm);
      expect(profile.tankLitres, isNull);
      expect(profile.ratedKmpl, isNull);
    });
  });
}
