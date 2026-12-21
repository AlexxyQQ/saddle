import '../../models/vehicle_model.dart';

abstract interface class IVehicleRemoteDataSource {
  Future<VehicleModel> scan();

  Future<void> connect({required String vehicleId});

  Future<void> disconnect();
}
