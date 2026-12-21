import 'package:freezed_annotation/freezed_annotation.dart';

import 'vehicle_search_status.dart';

part 'vehicle_search_notice.freezed.dart';

@freezed
abstract class VehicleSearchNotice with _$VehicleSearchNotice {
  const factory VehicleSearchNotice({
    required VehicleSearchStatus status,
    required String searchingTitle,
    required String connectedTitle,
    required String hint,
    required String stopLabel,
  }) = _VehicleSearchNotice;
}
