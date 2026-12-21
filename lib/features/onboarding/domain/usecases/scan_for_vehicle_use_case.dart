import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/vehicle.dart';
import '../repositories/vehicle_pairing_repository.dart';

@lazySingleton
class ScanForVehicleUseCase {
  const ScanForVehicleUseCase({required IVehiclePairingRepository repository})
    : _repository = repository;

  final IVehiclePairingRepository _repository;

  ResultFuture<Vehicle> call() => _repository.scan();
}
