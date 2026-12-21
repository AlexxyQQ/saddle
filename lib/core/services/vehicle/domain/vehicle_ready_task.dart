import 'enums/vehicle_model.dart';
import 'vehicle_link.dart';

abstract interface class IVehicleReadyTask {
  Future<void> onReady({
    required IVehicleLink link,
    required VehicleModel model,
  });
}
