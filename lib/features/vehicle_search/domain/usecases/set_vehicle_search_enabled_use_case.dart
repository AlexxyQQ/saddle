import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/vehicle_search_repository.dart';

@lazySingleton
class SetVehicleSearchEnabledUseCase {
  const SetVehicleSearchEnabledUseCase({
    required IVehicleSearchRepository repository,
  }) : _repository = repository;

  final IVehicleSearchRepository _repository;

  ResultFuture<void> call({required bool enabled}) =>
      _repository.setEnabled(enabled: enabled);
}
