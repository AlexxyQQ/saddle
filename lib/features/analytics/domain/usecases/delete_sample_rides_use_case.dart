import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class DeleteSampleRidesUseCase {
  const DeleteSampleRidesUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<void> call() => _repository.deleteSamples();
}
