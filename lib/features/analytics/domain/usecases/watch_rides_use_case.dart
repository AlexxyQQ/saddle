import 'package:injectable/injectable.dart';

import '../entities/ride_record.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class WatchRidesUseCase {
  const WatchRidesUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  Stream<List<RideRecord>> call() => _repository.watchRides();
}
