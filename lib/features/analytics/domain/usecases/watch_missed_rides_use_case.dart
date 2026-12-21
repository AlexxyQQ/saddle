import 'package:injectable/injectable.dart';

import '../entities/missed_ride.dart';
import '../repositories/missed_ride_repository.dart';

@lazySingleton
class WatchMissedRidesUseCase {
  const WatchMissedRidesUseCase({required IMissedRideRepository repository})
    : _repository = repository;

  final IMissedRideRepository _repository;

  Stream<List<MissedRide>> call() => _repository.watch();
}
