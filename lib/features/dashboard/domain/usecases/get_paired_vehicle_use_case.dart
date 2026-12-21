import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/entities/paired_vehicle.dart';
import '../repositories/vehicle_session_repository.dart';

@lazySingleton
class GetPairedVehicleUseCase {
  const GetPairedVehicleUseCase({required IVehicleSessionRepository repository})
    : _repository = repository;

  final IVehicleSessionRepository _repository;

  ResultFuture<PairedVehicle?> call() => _repository.pairedVehicle();
}
