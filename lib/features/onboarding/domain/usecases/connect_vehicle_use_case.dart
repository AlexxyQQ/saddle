import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/vehicle.dart';
import '../repositories/vehicle_pairing_repository.dart';

@lazySingleton
class ConnectVehicleUseCase {
  const ConnectVehicleUseCase({required IVehiclePairingRepository repository})
    : _repository = repository;

  final IVehiclePairingRepository _repository;

  ResultFuture<void> call({required Vehicle vehicle}) =>
      _repository.connect(vehicle: vehicle);
}
