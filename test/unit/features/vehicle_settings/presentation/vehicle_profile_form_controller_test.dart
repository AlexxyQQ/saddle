import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/vehicle_profile_date_field.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/vehicle_profile_form_field.dart';
import 'package:saddle/features/vehicle_settings/presentation/forms/vehicle_profile_form_controller.dart';

import '../../../../widget/helpers/test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadTestTranslations);

  late VehicleProfileFormController form;

  VehicleProfileFormController build({
    VehicleProfile profile = const VehicleProfile(),
    VehicleModel model = VehicleModel.ntorqU812,
  }) => form = VehicleProfileFormController(profile: profile, model: model);

  tearDown(() => form.dispose());

  group('typical values', () {
    test('hints show the typical figure for the series', () {
      build();
      expect(
        form.hintOf(field: VehicleProfileFormField.tank),
        'Typical for Ntorq: 5.8 L',
      );
      expect(
        form.hintOf(field: VehicleProfileFormField.kmpl),
        'Typical for Ntorq: 42 km/l',
      );
      expect(
        form.hintOf(field: VehicleProfileFormField.serviceKm),
        'Typical for Ntorq: 3000 km',
      );
      expect(
        form.hintOf(field: VehicleProfileFormField.serviceMonths),
        'Typical for Ntorq: 6 months',
      );
      expect(form.hintOf(field: VehicleProfileFormField.fullRange), isNull);
      expect(form.hintOf(field: VehicleProfileFormField.registration), isNull);
    });

    test('use typical fills the blanks with the model specs', () {
      build();
      expect(form.canUseTypical, isTrue);
      form.useTypical();
      expect(
        form.toProfile(),
        const VehicleProfile().withDefaults(
          specs: VehicleModel.ntorqU812.specs,
        ),
      );
      expect(form.canUseTypical, isFalse);
    });

    test('use typical never overwrites what the rider typed', () {
      build(
        profile: const VehicleProfile(tankLitres: 7, serviceIntervalKm: 4000),
      );
      form.useTypical();
      final profile = form.toProfile();
      expect(profile.tankLitres, 7);
      expect(profile.serviceIntervalKm, 4000);
      expect(profile.ratedKmpl, 42);
      expect(profile.serviceIntervalMonths, 6);
    });

    test('electric scooters offer a full-charge range instead', () {
      build(model: VehicleModel.iqubeU347);
      expect(form.electric, isTrue);
      expect(form.fuelFields, [VehicleProfileFormField.fullRange]);
      expect(form.hintOf(field: VehicleProfileFormField.tank), isNull);
      expect(
        form.hintOf(field: VehicleProfileFormField.fullRange),
        'Typical for iQube: 75 km',
      );
      expect(form.showsPuc, isFalse);
      expect(
        form.visibleDates,
        isNot(contains(VehicleProfileDateField.pucExpiry)),
      );
      form.useTypical();
      final profile = form.toProfile();
      expect(profile.fullRangeKm, 75);
      expect(profile.tankLitres, isNull);
    });
  });

  group('validation', () {
    test('errors stay hidden until the field is left or submitted', () {
      build();
      form.texts[VehicleProfileFormField.tank]!.text = '99';
      expect(form.errorOf(field: VehicleProfileFormField.tank), isNull);
      expect(form.validate(), isFalse);
      expect(
        form.errorOf(field: VehicleProfileFormField.tank),
        'Enter a value between 1 and 30',
      );
    });

    test('every numeric field enforces its sane range', () {
      build();
      final cases = <VehicleProfileFormField, (String, String)>{
        VehicleProfileFormField.tank: ('0.5', '30.5'),
        VehicleProfileFormField.kmpl: ('4', '151'),
        VehicleProfileFormField.fullRange: ('9', '501'),
        VehicleProfileFormField.serviceKm: ('499', '20001'),
        VehicleProfileFormField.serviceMonths: ('0', '25'),
      };
      for (final entry in cases.entries) {
        expect(
          entry.key.error(text: entry.value.$1),
          isNotNull,
          reason: '${entry.key}',
        );
        expect(
          entry.key.error(text: entry.value.$2),
          isNotNull,
          reason: '${entry.key}',
        );
        expect(
          entry.key.error(text: '${entry.key.min}'),
          isNull,
          reason: '${entry.key}',
        );
        expect(
          entry.key.error(text: '${entry.key.max}'),
          isNull,
          reason: '${entry.key}',
        );
      }
    });

    test('blank is fine and garbage is rejected', () {
      build();
      expect(VehicleProfileFormField.tank.error(text: '  '), isNull);
      expect(
        VehicleProfileFormField.tank.error(text: 'abc'),
        'Enter a valid number',
      );
      expect(
        VehicleProfileFormField.serviceKm.error(text: '12.5'),
        'Enter a valid number',
      );
      expect(VehicleProfileFormField.tank.error(text: '5,8'), isNull);
      expect(
        VehicleProfileFormField.registration.error(text: 'anything'),
        isNull,
      );
    });

    test('a valid form passes', () {
      build(profile: const VehicleProfile(tankLitres: 5.8, ratedKmpl: 42));
      expect(form.validate(), isTrue);
      expect(form.isValid, isTrue);
    });
  });

  group('profile', () {
    test('starts clean and turns dirty on edits and dates', () {
      build(profile: const VehicleProfile(tankLitres: 5.8));
      expect(form.isDirty, isFalse);
      form.texts[VehicleProfileFormField.tank]!.text = '6';
      expect(form.isDirty, isTrue);
      form.texts[VehicleProfileFormField.tank]!.text = '5.8';
      expect(form.isDirty, isFalse);
      form.setDate(
        field: VehicleProfileDateField.insuranceExpiry,
        value: DateTime(2027, 3, 4),
      );
      expect(form.isDirty, isTrue);
      expect(form.toProfile().insuranceExpiry, DateTime(2027, 3, 4));
      form.setDate(field: VehicleProfileDateField.insuranceExpiry);
      expect(form.isDirty, isFalse);
    });

    test('collects every field, trims text and upper-cases the plate', () {
      build();
      form.texts[VehicleProfileFormField.registration]!.text = ' ba 1 pa 1234 ';
      form.texts[VehicleProfileFormField.purchaseOdometer]!.text = '12';
      form.texts[VehicleProfileFormField.tank]!.text = '5,8';
      form.texts[VehicleProfileFormField.kmpl]!.text = '41.5';
      form.texts[VehicleProfileFormField.serviceKm]!.text = '3000';
      form.texts[VehicleProfileFormField.serviceMonths]!.text = '6';
      form.texts[VehicleProfileFormField.lastServiceOdometer]!.text = '2000';
      form.texts[VehicleProfileFormField.notes]!.text = '  Blue  ';
      form
        ..setDate(
          field: VehicleProfileDateField.purchaseDate,
          value: DateTime(2025),
        )
        ..setDate(
          field: VehicleProfileDateField.lastServiceDate,
          value: DateTime(2025, 6),
        )
        ..setDate(
          field: VehicleProfileDateField.pucExpiry,
          value: DateTime(2027),
        );
      expect(
        form.toProfile(),
        VehicleProfile(
          registration: 'BA 1 PA 1234',
          purchaseDate: DateTime(2025),
          purchaseOdometerKm: 12,
          tankLitres: 5.8,
          ratedKmpl: 41.5,
          lastServiceDate: DateTime(2025, 6),
          lastServiceOdometerKm: 2000,
          serviceIntervalKm: 3000,
          serviceIntervalMonths: 6,
          pucExpiry: DateTime(2027),
          notes: 'Blue',
        ),
      );
    });

    test('keeps the learned mileage and reads it back', () {
      build(profile: const VehicleProfile(learnedKmpl: 39.5));
      expect(form.learnedKmpl, 39.5);
      form.texts[VehicleProfileFormField.tank]!.text = '5.8';
      expect(form.toProfile().learnedKmpl, 39.5);
    });

    test('blank fields clear the stored value', () {
      build(
        profile: const VehicleProfile(registration: 'AB 12', tankLitres: 5.8),
      );
      form.texts[VehicleProfileFormField.registration]!.text = '';
      form.texts[VehicleProfileFormField.tank]!.text = '';
      final profile = form.toProfile();
      expect(profile.registration, isNull);
      expect(profile.tankLitres, isNull);
    });
  });
}
