import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/composition/care_summary.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/presentation/bloc/care_state.dart';
import 'package:saddle/features/care/presentation/enums/care_view_status.dart';

import '../../../widget/helpers/test_app.dart';

void main() {
  setUpAll(loadTestTranslations);

  CareState ready({required int doneOdometerTenths}) => CareState(
    status: CareViewStatus.ready,
    snapshot: CareSnapshot(
      records: [
        CareRecord(
          item: CareItem.engineOil,
          everyKm: 1000,
          doneOdometerTenths: doneOdometerTenths,
        ),
      ],
      liveOdometerTenths: 14280,
    ),
    now: () => DateTime.utc(2025),
  );

  test('the most urgent item reads as all good with its distance left', () {
    final summary = CareSummary(state: ready(doneOdometerTenths: 10000));
    expect(summary.value, 'All good');
    expect(summary.detail, 'Engine oil: 572 km left');
  });

  test('an overdue item shows its urgency', () {
    final summary = CareSummary(state: ready(doneOdometerTenths: 1000));
    expect(summary.value, 'Overdue');
  });

  test('nothing loaded reads as not logged yet', () {
    const summary = CareSummary(state: CareState());
    expect(summary.value, 'Not logged yet');
    expect(summary.detail, isEmpty);
  });
}
