import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/missed_ride_repository.dart';

@lazySingleton
class DismissMissedRideUseCase {
  const DismissMissedRideUseCase({required IMissedRideRepository repository})
    : _repository = repository;

  final IMissedRideRepository _repository;

  ResultFuture<void> call({required int id}) => _repository.dismiss(id: id);
}
