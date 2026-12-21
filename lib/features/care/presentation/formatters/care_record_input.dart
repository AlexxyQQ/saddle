import '../../domain/entities/care_record.dart';
import 'fill_input.dart';

abstract final class CareRecordInput {
  static String everyText({required CareRecord record}) =>
      record.everyKm == null ? '' : '${record.everyKm}';

  static String kmText({required int? tenths}) =>
      tenths == null ? '' : '${tenths ~/ 10}';

  static CareRecord record({
    required CareRecord record,
    required String every,
    required String done,
  }) {
    final everyKm = FillInput.positive(text: every)?.round();
    final doneKm = FillInput.number(text: done);
    return record.copyWith(
      everyKm: everyKm ?? record.item.defaultEveryKm,
      doneOdometerTenths: doneKm == null || doneKm < 0
          ? null
          : (doneKm * 10).round(),
    );
  }
}
