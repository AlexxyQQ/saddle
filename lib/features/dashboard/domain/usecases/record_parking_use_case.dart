import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/parked_spot.dart';
import '../repositories/parking_repository.dart';

@lazySingleton
class RecordParkingUseCase {
  const RecordParkingUseCase({required IParkingRepository repository})
    : _repository = repository;

  final IParkingRepository _repository;

  ResultFuture<ParkedSpot> call() => _repository.recordParking();
}
