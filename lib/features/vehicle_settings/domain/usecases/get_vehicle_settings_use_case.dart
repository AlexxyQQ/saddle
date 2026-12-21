import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/vehicle_settings.dart';
import '../repositories/vehicle_settings_repository.dart';

@lazySingleton
class GetVehicleSettingsUseCase {
  const GetVehicleSettingsUseCase({
    required IVehicleSettingsRepository repository,
  }) : _repository = repository;

  final IVehicleSettingsRepository _repository;

  ResultFuture<VehicleSettings?> call() => _repository.load();
}
