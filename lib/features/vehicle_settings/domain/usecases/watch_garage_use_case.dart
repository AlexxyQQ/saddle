import 'package:injectable/injectable.dart';

import '../../../../core/services/vehicle/domain/entities/garage.dart';
import '../repositories/garage_repository.dart';

@lazySingleton
class WatchGarageUseCase {
  const WatchGarageUseCase({required IGarageRepository repository})
    : _repository = repository;

  final IGarageRepository _repository;

  Stream<Garage> call() => _repository.watch();
}
