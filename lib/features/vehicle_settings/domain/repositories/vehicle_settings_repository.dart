import '../../../../core/error/typedef.dart';
import '../entities/vehicle_display_info.dart';
import '../entities/vehicle_settings.dart';

abstract interface class IVehicleSettingsRepository {
  ResultFuture<VehicleSettings?> load();

  ResultFuture<void> save({required VehicleSettings settings});

  ResultFuture<void> sendToDisplay({required VehicleSettings settings});

  Stream<VehicleDisplayInfo> watchDisplayInfo();
}
