import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/missed_ride_repository.dart';

@lazySingleton
class RecordMissedRideUseCase {
  const RecordMissedRideUseCase({required IMissedRideRepository repository})
    : _repository = repository;

  final IMissedRideRepository _repository;

  ResultFuture<void> call({required int id}) => _repository.record(id: id);
}
