import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/care_item.dart';

part 'record_service_params.freezed.dart';

@freezed
abstract class RecordServiceParams with _$RecordServiceParams {
  const factory RecordServiceParams({
    required int odometerTenths,
    required DateTime date,
    @Default(<CareItem>[]) List<CareItem> items,
  }) = _RecordServiceParams;
}
