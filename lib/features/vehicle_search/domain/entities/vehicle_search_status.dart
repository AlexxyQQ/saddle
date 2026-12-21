import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/paired_vehicle.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../enums/vehicle_search_phase.dart';

part 'vehicle_search_status.freezed.dart';

@freezed
abstract class VehicleSearchStatus with _$VehicleSearchStatus {
  const VehicleSearchStatus._();

  const factory VehicleSearchStatus({
    @Default(VehicleSearchPhase.off) VehicleSearchPhase phase,
    @Default(false) bool persistent,
    PairedVehicle? vehicle,
  }) = _VehicleSearchStatus;

  factory VehicleSearchStatus.resolve({
    required bool enabled,
    required PairedVehicle? vehicle,
    required VehicleLinkStatus link,
    required bool suspended,
  }) => VehicleSearchStatus(
    phase: switch (link) {
      VehicleLinkStatus.connected => VehicleSearchPhase.connected,
      VehicleLinkStatus.connecting => VehicleSearchPhase.searching,
      VehicleLinkStatus.disconnected when !enabled => VehicleSearchPhase.off,
      VehicleLinkStatus.disconnected when vehicle == null =>
        VehicleSearchPhase.idle,
      VehicleLinkStatus.disconnected when suspended =>
        VehicleSearchPhase.paused,
      VehicleLinkStatus.disconnected => VehicleSearchPhase.searching,
    },
    persistent: enabled && vehicle != null,
    vehicle: vehicle,
  );

  String get vehicleName => vehicle?.name ?? '';
}
