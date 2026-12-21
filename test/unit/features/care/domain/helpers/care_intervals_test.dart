import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_specs.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/helpers/care_intervals.dart';

void main() {
  final oil = CareRecord.initial(item: CareItem.engineOil);

  CareRecord effective({
    required CareRecord record,
    VehicleProfile profile = const VehicleProfile(),
    VehicleSpecs specs = VehicleSpecs.apache,
  }) => CareIntervals.effective(record: record, profile: profile, specs: specs);

  test('engine oil follows the profile interval when not customised', () {
    final result = effective(
      record: oil,
      profile: const VehicleProfile(serviceIntervalKm: 5000),
    );
    expect(result.everyKm, 5000);
  });

  test('engine oil falls back to the model interval', () {
    expect(effective(record: oil).everyKm, 4000);
  });

  test('a zero profile interval is ignored', () {
    final result = effective(
      record: oil,
      profile: const VehicleProfile(serviceIntervalKm: 0),
    );
    expect(result.everyKm, 4000);
  });

  test('a customised interval and done odometer are untouched', () {
    const custom = CareRecord(
      item: CareItem.engineOil,
      everyKm: 2500,
      doneOdometerTenths: 100,
    );
    expect(
      effective(
        record: custom,
        profile: const VehicleProfile(serviceIntervalKm: 5000),
      ),
      custom,
    );
  });

  test('the done odometer survives the interval override', () {
    final stored = oil.copyWith(doneOdometerTenths: 70000);
    final result = effective(record: stored);
    expect(result.doneOdometerTenths, 70000);
    expect(result.everyKm, 4000);
  });

  test('empty paper dates fall back to the profile expiries', () {
    final profile = VehicleProfile(
      insuranceExpiry: DateTime(2027, 2),
      pucExpiry: DateTime(2027, 3),
    );
    expect(
      effective(
        record: CareRecord.initial(item: CareItem.insurance),
        profile: profile,
      ).due,
      DateTime(2027, 2),
    );
    expect(
      effective(
        record: CareRecord.initial(item: CareItem.puc),
        profile: profile,
      ).due,
      DateTime(2027, 3),
    );
  });

  test('a date the rider set wins over the profile', () {
    final record = CareRecord(item: CareItem.puc, due: DateTime(2026, 12));
    final result = effective(
      record: record,
      profile: VehicleProfile(pucExpiry: DateTime(2027)),
    );
    expect(result.due, DateTime(2026, 12));
  });

  test('other items are returned as they are', () {
    for (final item in [
      CareItem.airFilter,
      CareItem.brakes,
      CareItem.sparkPlug,
    ]) {
      final record = CareRecord.initial(item: item);
      expect(effective(record: record), record);
    }
  });

  test('all records are mapped in order', () {
    final records = [
      for (final item in CareItem.values) CareRecord.initial(item: item),
    ];
    final result = CareIntervals.effectiveAll(
      records: records,
      profile: const VehicleProfile(serviceIntervalKm: 5000),
      specs: VehicleSpecs.apache,
    );
    expect(result.map((record) => record.item), CareItem.values);
    expect(result.first.everyKm, 5000);
  });
}
