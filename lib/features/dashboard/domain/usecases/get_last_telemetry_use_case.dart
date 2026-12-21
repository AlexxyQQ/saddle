import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/telemetry_snapshot.dart';
import '../repositories/vehicle_session_repository.dart';

@lazySingleton
class GetLastTelemetryUseCase {
  const GetLastTelemetryUseCase({required IVehicleSessionRepository repository})
    : _repository = repository;

  final IVehicleSessionRepository _repository;

  ResultFuture<TelemetrySnapshot?> call() => _repository.lastTelemetry();
}
