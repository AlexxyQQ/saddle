import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_status.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/enums/care_urgency.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';
import 'package:saddle/features/care/presentation/formatters/care_format.dart';
import 'package:saddle/features/care/presentation/formatters/care_record_input.dart';
import 'package:saddle/features/care/presentation/formatters/fill_input.dart';

import '../../../../../widget/helpers/test_app.dart';

void main() {
  setUpAll(loadTestTranslations);

  test('fill input accepts a comma decimal and drops zero amounts', () {
    expect(
      FillInput.params(odometer: '123,4', litres: '0', cost: '', full: false),
      const AddFillParams(odometerTenths: 1234, full: false),
    );
    expect(
      FillInput.params(odometer: '10', litres: '3.5', cost: '350', full: true),
      const AddFillParams(
        odometerTenths: 100,
        full: true,
        litres: 3.5,
        cost: 350,
      ),
    );
  });

  test('fill input rejects a missing or zero odometer and bad numbers', () {
    expect(
      FillInput.params(odometer: '0', litres: '', cost: '', full: true),
      isNull,
    );
    expect(
      FillInput.params(odometer: '10', litres: 'x', cost: '', full: true),
      isNull,
    );
    expect(FillInput.odometerError(text: ''), 'Enter the odometer reading');
    expect(FillInput.odometerError(text: '12'), isNull);
    expect(FillInput.optionalError(text: '-1'), 'Enter a number');
    expect(FillInput.optionalError(text: ' '), isNull);
  });

  test('fill input prints whole amounts without decimals', () {
    expect(FillInput.text(value: 500), '500');
    expect(FillInput.text(value: 4.25), '4.25');
    expect(FillInput.text(value: null), '');
  });

  test('record input keeps the default interval and whole km', () {
    const record = CareRecord(
      item: CareItem.engineOil,
      everyKm: 2500,
      doneOdometerTenths: 12345,
    );
    expect(CareRecordInput.everyText(record: record), '2500');
    expect(CareRecordInput.kmText(tenths: 12345), '1234');
    expect(CareRecordInput.kmText(tenths: null), '');
    expect(
      CareRecordInput.record(record: record, every: '', done: '2000'),
      const CareRecord(
        item: CareItem.engineOil,
        everyKm: 3000,
        doneOdometerTenths: 20000,
      ),
    );
    expect(
      CareRecordInput.record(record: record, every: '4000', done: ''),
      const CareRecord(item: CareItem.engineOil, everyKm: 4000),
    );
  });

  test('status detail covers km, days and unset items', () {
    CareStatus status(CareItem item, {int? km, int? days}) => CareStatus(
      record: CareRecord.initial(item: item),
      urgency: CareUrgency.ok,
      kmLeft: km,
      daysLeft: days,
    );
    expect(
      CareFormat.detail(status: status(CareItem.brakes, km: 50)),
      '50 km left',
    );
    expect(
      CareFormat.detail(status: status(CareItem.brakes, km: -5)),
      '5 km overdue',
    );
    expect(
      CareFormat.detail(status: status(CareItem.puc, days: 3)),
      'Expires in 3 days',
    );
    expect(
      CareFormat.detail(status: status(CareItem.puc, days: -2)),
      'Expired 2 days ago',
    );
    expect(
      CareFormat.detail(status: status(CareItem.puc)),
      'Set the expiry date',
    );
    expect(
      CareFormat.summary(status: status(CareItem.brakes)),
      'Brakes: Every 6000 km. Mark it done after the next service.',
    );
  });
}
