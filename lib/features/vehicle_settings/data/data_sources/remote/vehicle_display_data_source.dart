import '../../../domain/entities/vehicle_display_info.dart';

abstract interface class IVehicleDisplayDataSource {
  VehicleDisplayInfo current();

  Stream<VehicleDisplayInfo> watch();

  Future<void> reload();

  Future<void> sendText();
}
