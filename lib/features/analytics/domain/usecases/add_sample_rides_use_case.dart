import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class AddSampleRidesUseCase {
  const AddSampleRidesUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<void> call() => _repository.addSamples();
}
