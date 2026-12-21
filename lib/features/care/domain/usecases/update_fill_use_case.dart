import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/fill.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class UpdateFillUseCase {
  const UpdateFillUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  ResultFuture<void> call({required Fill fill}) =>
      _repository.updateFill(fill: fill);
}
