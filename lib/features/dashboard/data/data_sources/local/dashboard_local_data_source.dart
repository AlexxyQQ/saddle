import '../../models/parked_spot_model.dart';
import '../../models/vehicle_telemetry_model.dart';

abstract interface class IDashboardLocalDataSource {
  VehicleTelemetryModel? readTelemetry({required String address});
  Future<void> saveTelemetry({
    required String address,
    required VehicleTelemetryModel model,
  });
  Future<void> clearTelemetry({required String address});

  ParkedSpotModel? readParked();
  Future<void> saveParked({required ParkedSpotModel model});
}
