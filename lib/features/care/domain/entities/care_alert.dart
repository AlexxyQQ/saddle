import 'package:freezed_annotation/freezed_annotation.dart';

import 'care_status.dart';

part 'care_alert.freezed.dart';

@freezed
sealed class CareAlert with _$CareAlert {
  const factory CareAlert.refuel({
    required double odometerKm,
    required int fromBars,
    required int toBars,
  }) = CareRefuelAlert;

  const factory CareAlert.lowFuel({int? rangeKm, int? bars}) = CareLowFuelAlert;

  const factory CareAlert.due({required List<CareStatus> items}) = CareDueAlert;
}
