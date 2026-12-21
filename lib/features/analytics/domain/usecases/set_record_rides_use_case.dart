import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class SetRecordRidesUseCase {
  const SetRecordRidesUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<void> call({required bool enabled}) =>
      _repository.setRecordRides(enabled: enabled);
}
