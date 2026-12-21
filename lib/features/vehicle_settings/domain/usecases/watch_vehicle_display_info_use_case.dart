import 'package:injectable/injectable.dart';

import '../entities/vehicle_display_info.dart';
import '../repositories/vehicle_settings_repository.dart';

@lazySingleton
class WatchVehicleDisplayInfoUseCase {
  const WatchVehicleDisplayInfoUseCase({
    required IVehicleSettingsRepository repository,
  }) : _repository = repository;

  final IVehicleSettingsRepository _repository;

  Stream<VehicleDisplayInfo> call() => _repository.watchDisplayInfo();
}
