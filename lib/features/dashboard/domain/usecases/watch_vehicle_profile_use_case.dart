import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../repositories/vehicle_session_repository.dart';

@lazySingleton
class WatchVehicleProfileUseCase {
  const WatchVehicleProfileUseCase({
    required IVehicleSessionRepository repository,
  }) : _repository = repository;

  final IVehicleSessionRepository _repository;

  Stream<VehicleProfile> call() => _repository.watchProfile();
}
