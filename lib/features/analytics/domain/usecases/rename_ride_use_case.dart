import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class RenameRideUseCase {
  const RenameRideUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<void> call({required int id, required String? name}) =>
      _repository.rename(
        id: id,
        name: name?.trim().isEmpty ?? true ? null : name!.trim(),
      );
}
