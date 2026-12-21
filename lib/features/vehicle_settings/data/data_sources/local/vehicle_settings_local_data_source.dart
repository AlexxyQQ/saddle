import '../../../domain/entities/vehicle_settings.dart';

abstract interface class IVehicleSettingsLocalDataSource {
  VehicleSettings? read();

  Future<void> save({required VehicleSettings settings});
}
