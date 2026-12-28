import '../../../../core/error/typedef.dart';
import '../entities/vehicle_status.dart';

abstract interface class IVehicleStatusRepository {
  Stream<VehicleStatus> watch();

  ResultFuture<void> resetSession();

  Future<void> dispose();
}
