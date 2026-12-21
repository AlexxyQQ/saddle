import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../repositories/vehicle_session_repository.dart';

@lazySingleton
class WatchVehicleStatusUseCase {
  const WatchVehicleStatusUseCase({
    required IVehicleSessionRepository repository,
  }) : _repository = repository;

  final IVehicleSessionRepository _repository;

  Stream<VehicleLinkStatus> call() => _repository.watchStatus();
}
