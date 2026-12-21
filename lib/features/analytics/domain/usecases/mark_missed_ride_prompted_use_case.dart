import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/missed_ride_repository.dart';

@lazySingleton
class MarkMissedRidePromptedUseCase {
  const MarkMissedRidePromptedUseCase({
    required IMissedRideRepository repository,
  }) : _repository = repository;

  final IMissedRideRepository _repository;

  ResultFuture<void> call({required int id}) =>
      _repository.markPrompted(id: id);
}
