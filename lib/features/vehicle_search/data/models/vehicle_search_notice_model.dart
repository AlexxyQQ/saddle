import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/vehicle_search_notice.dart';
import '../../domain/enums/vehicle_search_phase.dart';

part 'vehicle_search_notice_model.freezed.dart';
part 'vehicle_search_notice_model.g.dart';

@freezed
abstract class VehicleSearchNoticeModel with _$VehicleSearchNoticeModel {
  const factory VehicleSearchNoticeModel({
    required bool active,
    required bool persistent,
    required bool connected,
    required String searching,
    required String connectedTitle,
    required String hint,
    required String stop,
    String? address,
  }) = _VehicleSearchNoticeModel;

  factory VehicleSearchNoticeModel.fromJson(Map<String, dynamic> json) =>
      _$VehicleSearchNoticeModelFromJson(json);

  factory VehicleSearchNoticeModel.fromEntity({
    required VehicleSearchNotice notice,
  }) => VehicleSearchNoticeModel(
    active: notice.status.phase.runsService,
    persistent: notice.status.persistent,
    connected: notice.status.phase == VehicleSearchPhase.connected,
    searching: notice.searchingTitle,
    connectedTitle: notice.connectedTitle,
    hint: notice.hint,
    stop: notice.stopLabel,
    address: notice.status.vehicle?.address,
  );
}
