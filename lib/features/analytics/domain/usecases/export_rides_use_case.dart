import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/ride_repository.dart';

@lazySingleton
class ExportRidesUseCase {
  const ExportRidesUseCase({required IRideRepository repository})
    : _repository = repository;

  final IRideRepository _repository;

  ResultFuture<bool> call() => _repository.export();
}
