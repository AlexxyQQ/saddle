import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/entities/care_status.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/entities/fuel_span.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/enums/care_urgency.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';

void main() {
  test('an auto fill without litres is pending', () {
    const fill = Fill(id: 1, t: 1, odometerTenths: 10, full: true, auto: true);
    expect(fill.pendingLitres, isTrue);
    expect(fill.copyWith(litres: 4).pendingLitres, isFalse);
    expect(fill.copyWith(auto: false).pendingLitres, isFalse);
  });

  test('editing a fill keeps its id, time and origin', () {
    const fill = Fill(id: 7, t: 9, odometerTenths: 10, full: true, auto: true);
    final edited = fill.edited(
      params: const AddFillParams(
        odometerTenths: 20,
        full: false,
        litres: 3,
        cost: 300,
      ),
    );
    expect(
      edited,
      const Fill(
        id: 7,
        t: 9,
        odometerTenths: 20,
        full: false,
        auto: true,
        litres: 3,
        cost: 300,
      ),
    );
  });

  test('a new record takes the item default interval', () {
    expect(CareRecord.initial(item: CareItem.engineOil).everyKm, 3000);
    expect(CareRecord.initial(item: CareItem.insurance).everyKm, isNull);
  });

  test('the low fuel limit is clamped to 10 to 60 km', () {
    expect(const CareSettings(lowFuelKm: 2).clampedLowFuelKm, 10);
    expect(const CareSettings(lowFuelKm: 99).clampedLowFuelKm, 60);
    expect(const CareSettings().clampedLowFuelKm, 25);
  });

  test('the snapshot prefers the live odometer over the saved reading', () {
    const reading = BikeReading(t: 0, odometerTenths: 100);
    expect(const CareSnapshot(reading: reading).odometerTenths, 100);
    expect(
      const CareSnapshot(
        reading: reading,
        liveOdometerTenths: 200,
      ).odometerTenths,
      200,
    );
    expect(const CareSnapshot().odometerTenths, isNull);
  });

  test('a span reports km and km per litre', () {
    const span = FuelSpan(fromTenths: 0, toTenths: 1500, litres: 3);
    expect(span.km, 150);
    expect(span.kmpl, 50);
  });

  test('display text covers every shape', () {
    CareStatus status({int? km, int? days, CareItem item = CareItem.puc}) =>
        CareStatus(
          record: CareRecord(item: item),
          urgency: CareUrgency.soon,
          kmLeft: km,
          daysLeft: days,
        );
    expect(status(km: -1, item: CareItem.brakes).displayText, 'BRAKES OVERDUE');
    expect(status(days: 3).displayText, 'PUC IN 3 D');
    expect(status(days: -3).displayText, 'PUC EXPIRED');
    expect(status().displayText, 'PUC DUE');
    expect(status(km: 5, item: CareItem.sparkPlug).displayText, 'PLUG IN 5 KM');
    expect(
      status(km: 5, item: CareItem.airFilter).displayText,
      'FILTER IN 5 KM',
    );
  });
}
