import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/enums/care_urgency.dart';
import 'package:saddle/features/care/domain/enums/service_status.dart';
import 'package:saddle/features/care/domain/enums/service_vehicle_kind.dart';
import 'package:saddle/features/care/presentation/bloc/care_bloc.dart';

import '../../../../../widget/helpers/test_app.dart';

DateTime now() => DateTime(2026, 11, 6);

void main() {
  const auto = Fill(id: 3, t: 0, odometerTenths: 4000, full: true, auto: true);
  const first = Fill(
    id: 1,
    t: 0,
    odometerTenths: 1000,
    full: true,
    auto: false,
    litres: 5,
    cost: 500,
  );
  const second = Fill(
    id: 2,
    t: 0,
    odometerTenths: 3000,
    full: true,
    auto: false,
    litres: 4,
    cost: 420,
  );
  final records = [
    for (final item in CareItem.values)
      item == CareItem.engineOil
          ? const CareRecord(
              item: CareItem.engineOil,
              everyKm: 3000,
              doneOdometerTenths: 0,
            )
          : CareRecord.initial(item: item),
  ];

  setUpAll(() async {
    loadTestTranslations();
    await initializeDateFormatting('en_GB');
  });

  CareState state({bool ev = false, int? odo = 29000, List<Fill>? fills}) =>
      CareState(
        snapshot: CareSnapshot(
          fills: fills ?? const [auto, second, first],
          records: records,
          reading: BikeReading(t: 0, odometerTenths: odo),
          ev: ev,
        ),
        now: now,
      );

  test('statuses follow the odometer and hide engine items on EVs', () {
    expect(state().statuses.first.urgency, CareUrgency.soon);
    expect(state().statuses, hasLength(CareItem.values.length));
    expect(state(ev: true).statuses.map((s) => s.record.item), [
      CareItem.brakes,
      CareItem.insurance,
    ]);
  });

  test('mileage, last span and cost per km come from full fills', () {
    final value = state();
    expect(value.averageKmpl, closeTo(50, 0.001));
    expect(value.mileageText, '50.0 km/L');
    expect(value.lastMileageText, 'Last fill-to-fill 50.0 km/L');
    expect(value.costText, '₹2.10 per km');
    final empty = state(fills: const []);
    expect(empty.mileageText, 'Log two full fills to see your mileage.');
    expect(empty.lastMileageText, isNull);
    expect(empty.costText, isNull);
  });

  test('a detected refuel without litres is pending except on EVs', () {
    expect(state().pendingRefuel, auto);
    expect(state().pendingRefuelText, 'Refuel at 400.0 km: add the litres');
    expect(state(ev: true).pendingRefuel, isNull);
    expect(state(fills: const [first]).pendingRefuelText, isNull);
  });

  test('odometer text and mark-done depend on a known odometer', () {
    expect(state().odometerText, 'Odometer 2900.0 km');
    expect(state().canMarkDone, isTrue);
    expect(state().doneNowText, 'Done now at 2900.0 km');
    final unknown = state(odo: null);
    expect(
      unknown.odometerText,
      'Connect the scooter once so Saddle knows the odometer.',
    );
    expect(unknown.canMarkDone, isFalse);
    expect(unknown.doneNowText, isNull);
    expect(unknown.suggestedOdometerKm, isNull);
    expect(state().suggestedOdometerKm, 2900);
  });

  test('fill labels describe the stop', () {
    final value = state();
    expect(value.fillTitle(fill: first), '100.0 km');
    expect(value.fillDetail(fill: first), contains('5.0 L · ₹500.00'));
    expect(
      value.fillDetail(fill: auto),
      allOf(contains('Litres not added'), contains('Detected')),
    );
    expect(
      value.fillDetail(fill: first.copyWith(full: false)),
      contains('Partial'),
    );
    expect(value.fillDeleteLabel(fill: first), 'Delete the fill at 100.0 km');
    expect(value.fillEditLabel(fill: first), 'Edit the fill at 100.0 km');
  });

  test('record lookup falls back to defaults', () {
    expect(
      const CareState().recordOf(item: CareItem.brakes),
      CareRecord.initial(item: CareItem.brakes),
    );
  });

  test('error text and low fuel text read at display time', () {
    expect(const CareState().errorText, isNull);
    expect(const CareState(failure: Failure.unknown()).errorText, isNotEmpty);
    expect(const CareState().lowFuelText, 'Alert below 25 km of range');
  });

  group('service guide', () {
    CareState guide({
      VehicleProfile profile = const VehicleProfile(),
      VehicleModel? model = VehicleModel.ntorqU812,
      int? odo = 29000,
      bool ev = false,
    }) => CareState(
      snapshot: CareSnapshot(
        records: records,
        reading: odo == null ? null : BikeReading(t: 0, odometerTenths: odo),
        profile: profile,
        model: model,
        ev: ev,
      ),
      now: now,
    );

    test('builds the plan from the profile, model and odometer', () {
      final plan = guide(
        profile: VehicleProfile(
          purchaseDate: DateTime(2026, 9),
          purchaseOdometerKm: 10,
          serviceIntervalKm: 3000,
          serviceIntervalMonths: 6,
        ),
      ).servicePlan;
      expect(plan.vehicle, ServiceVehicleKind.scooter);
      expect(plan.detailsMissing, isFalse);
      expect(plan.next!.dueKm, 1010);
      expect(plan.next!.status, ServiceStatus.overdue);
      expect(plan.entries.first.kmLeft, 1010 - 2900);
    });

    test('an electric model gets the electric checklist', () {
      final plan = guide(model: VehicleModel.iqubeU829, ev: true).servicePlan;
      expect(plan.vehicle, ServiceVehicleKind.electric);
      expect(plan.intervalKm, 6000);
    });

    test('marking a service done needs an odometer', () {
      expect(guide().canMarkServiceDone, isTrue);
      expect(guide(odo: null).canMarkServiceDone, isFalse);
    });

    test('documents list only the dated papers', () {
      expect(guide().documents.map((status) => status.record.item), [
        CareItem.insurance,
        CareItem.puc,
      ]);
      expect(guide(ev: true).documents.map((status) => status.record.item), [
        CareItem.insurance,
      ]);
    });
  });
}
