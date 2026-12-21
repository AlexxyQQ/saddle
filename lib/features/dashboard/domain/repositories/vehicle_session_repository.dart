import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/entities/paired_vehicle.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../entities/telemetry_snapshot.dart';

abstract interface class IVehicleSessionRepository {
  Stream<VehicleLinkStatus> watchStatus();

  Stream<VehicleTelemetry> watchTelemetry();

  Stream<VehicleProfile> watchProfile();

  ResultFuture<PairedVehicle?> pairedVehicle();

  ResultFuture<TelemetrySnapshot?> lastTelemetry();

  ResultFuture<void> connect();

  ResultFuture<void> disconnect();

  Future<void> dispose();
}
