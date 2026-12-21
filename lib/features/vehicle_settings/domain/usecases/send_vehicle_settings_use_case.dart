import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/vehicle_settings.dart';
import '../repositories/vehicle_settings_repository.dart';
import 'save_vehicle_settings_use_case.dart';

@lazySingleton
class SendVehicleSettingsUseCase {
  const SendVehicleSettingsUseCase({
    required IVehicleSettingsRepository repository,
  }) : _repository = repository;

  final IVehicleSettingsRepository _repository;

  ResultFuture<void> call({required VehicleSettings settings}) =>
      _repository.sendToDisplay(
        settings: SaveVehicleSettingsUseCase.normalize(settings: settings),
      );
}
