import 'entities/vehicle_display_settings.dart';

abstract interface class IVehicleDisplaySettingsStore {
  VehicleDisplaySettings read();

  Future<void> save({required VehicleDisplaySettings settings});
}
