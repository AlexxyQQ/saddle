import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class DeleteRideUseCase {
  const DeleteRideUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<void> call({required int id}) => _repository.delete(id: id);
}
