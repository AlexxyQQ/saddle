import 'package:injectable/injectable.dart';

import '../repositories/vehicle_search_repository.dart';

@lazySingleton
class WatchVehicleSearchEnabledUseCase {
  const WatchVehicleSearchEnabledUseCase({
    required IVehicleSearchRepository repository,
  }) : _repository = repository;

  final IVehicleSearchRepository _repository;

  Stream<bool> call() => _repository.watchEnabled();
}
