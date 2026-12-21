import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../repositories/vehicle_session_repository.dart';

@lazySingleton
class WatchVehicleTelemetryUseCase {
  const WatchVehicleTelemetryUseCase({
    required IVehicleSessionRepository repository,
  }) : _repository = repository;

  final IVehicleSessionRepository _repository;

  Stream<VehicleTelemetry> call() => _repository.watchTelemetry();
}
