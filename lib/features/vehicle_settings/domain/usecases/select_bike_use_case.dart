import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/garage_repository.dart';

@lazySingleton
class SelectBikeUseCase {
  const SelectBikeUseCase({required IGarageRepository repository})
    : _repository = repository;

  final IGarageRepository _repository;

  ResultFuture<void> call({required String address}) =>
      _repository.select(address: address);
}
