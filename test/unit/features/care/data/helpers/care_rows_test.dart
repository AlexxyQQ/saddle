import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/care/data/helpers/care_rows.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';

void main() {
  test('due text is an ISO day', () {
    expect(CareRows.dueText(due: DateTime(987, 3, 4)), '0987-03-04');
    expect(CareRows.dueText(due: null), isNull);
  });

  test('item rows map by code and fill missing items with defaults', () {
    final records = CareRows.records(
      rows: const [
        ItemRow(bike: 'A', item: 'BRAKES', everyKm: 5000, doneOdo: 10),
        ItemRow(bike: 'A', item: 'PUC', due: '2027-01-02'),
        ItemRow(bike: 'A', item: 'UNKNOWN'),
      ],
    );
    expect(records.map((record) => record.item), CareItem.values);
    expect(
      records.firstWhere((r) => r.item == CareItem.brakes),
      const CareRecord(
        item: CareItem.brakes,
        everyKm: 5000,
        doneOdometerTenths: 10,
      ),
    );
    expect(
      records.firstWhere((r) => r.item == CareItem.puc).due,
      DateTime(2027, 1, 2),
    );
    expect(
      records.firstWhere((r) => r.item == CareItem.sparkPlug).everyKm,
      12000,
    );
  });

  test('a malformed due date reads as unset', () {
    final record = CareRows.record(
      row: const ItemRow(bike: 'A', item: 'INSURANCE', due: 'soon'),
    );
    expect(record?.due, isNull);
  });
}
