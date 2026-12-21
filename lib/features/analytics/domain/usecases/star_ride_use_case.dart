import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class StarRideUseCase {
  const StarRideUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<void> call({required int id, required bool starred}) =>
      _repository.setStarred(id: id, starred: starred);
}
