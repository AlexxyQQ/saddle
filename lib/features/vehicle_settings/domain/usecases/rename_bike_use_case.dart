import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/garage_repository.dart';

@lazySingleton
class RenameBikeUseCase {
  const RenameBikeUseCase({required IGarageRepository repository})
    : _repository = repository;

  final IGarageRepository _repository;

  ResultFuture<void> call({required String address, required String name}) =>
      _repository.rename(address: address, name: name.trim());
}
