import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/enums/care_urgency.dart';

void main() {
  test('care item defaults are fixed', () {
    expect(
      {for (final item in CareItem.values) item: item.defaultEveryKm},
      {
        CareItem.engineOil: 3000,
        CareItem.airFilter: 12000,
        CareItem.brakes: 6000,
        CareItem.sparkPlug: 12000,
        CareItem.insurance: null,
        CareItem.puc: null,
      },
    );
    expect(CareItem.values.where((item) => item.byDate), [
      CareItem.insurance,
      CareItem.puc,
    ]);
  });

  test('codes round-trip the stored item names', () {
    expect(CareItem.values.map((item) => item.code), [
      'ENGINE_OIL',
      'AIR_FILTER',
      'BRAKES',
      'SPARK_PLUG',
      'INSURANCE',
      'PUC',
    ]);
    for (final item in CareItem.values) {
      expect(CareItem.fromCode(code: item.code), item);
    }
    expect(CareItem.fromCode(code: 'CHAIN'), isNull);
  });

  test('only soon and overdue are due, overdue ranks first', () {
    expect(CareUrgency.values.where((urgency) => urgency.isDue), [
      CareUrgency.soon,
      CareUrgency.overdue,
    ]);
    final ranked = [...CareUrgency.values]
      ..sort((a, b) => a.rank.compareTo(b.rank));
    expect(ranked, [
      CareUrgency.overdue,
      CareUrgency.soon,
      CareUrgency.ok,
      CareUrgency.unknown,
    ]);
  });
}
