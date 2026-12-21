import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/vehicle_pairing_repository.dart';

@lazySingleton
class DisconnectVehicleUseCase {
  const DisconnectVehicleUseCase({
    required IVehiclePairingRepository repository,
  }) : _repository = repository;

  final IVehiclePairingRepository _repository;

  ResultFuture<void> call() => _repository.disconnect();
}
