import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/vehicle_session_repository.dart';

@lazySingleton
class DisconnectVehicleSessionUseCase {
  const DisconnectVehicleSessionUseCase({
    required IVehicleSessionRepository repository,
  }) : _repository = repository;

  final IVehicleSessionRepository _repository;

  ResultFuture<void> call() => _repository.disconnect();
}
