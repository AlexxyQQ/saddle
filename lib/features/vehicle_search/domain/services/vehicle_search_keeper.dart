import '../entities/vehicle_search_status.dart';

abstract interface class IVehicleSearchKeeper {
  VehicleSearchStatus get current;

  Stream<VehicleSearchStatus> watch();

  void start();

  Future<void> stop();

  Future<void> dispose();
}
