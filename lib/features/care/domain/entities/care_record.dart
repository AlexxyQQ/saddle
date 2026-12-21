import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/care_item.dart';

part 'care_record.freezed.dart';

@freezed
abstract class CareRecord with _$CareRecord {
  const factory CareRecord({
    required CareItem item,
    int? everyKm,
    int? doneOdometerTenths,
    DateTime? due,
  }) = _CareRecord;

  factory CareRecord.initial({required CareItem item}) =>
      CareRecord(item: item, everyKm: item.defaultEveryKm);
}
