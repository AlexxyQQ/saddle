import 'package:injectable/injectable.dart';

import '../entities/vehicle_status.dart';
import '../repositories/vehicle_status_repository.dart';

@lazySingleton
class WatchVehicleStatusUseCase {
  const WatchVehicleStatusUseCase({
    required IVehicleStatusRepository repository,
  }) : _repository = repository;

  final IVehicleStatusRepository _repository;

  Stream<VehicleStatus> call() => _repository.watch();
}
