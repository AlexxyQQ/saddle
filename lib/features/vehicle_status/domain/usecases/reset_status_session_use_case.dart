import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/vehicle_status_repository.dart';

@lazySingleton
class ResetStatusSessionUseCase {
  const ResetStatusSessionUseCase({
    required IVehicleStatusRepository repository,
  }) : _repository = repository;

  final IVehicleStatusRepository _repository;

  ResultFuture<void> call() => _repository.resetSession();
}
