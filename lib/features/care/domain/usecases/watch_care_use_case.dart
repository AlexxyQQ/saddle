import 'package:injectable/injectable.dart';

import '../entities/care_snapshot.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class WatchCareUseCase {
  const WatchCareUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  Stream<CareSnapshot> call() => _repository.watch();
}
