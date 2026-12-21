import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../params/add_fill_params.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class AddFillUseCase {
  const AddFillUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  ResultFuture<void> call({required AddFillParams params}) =>
      _repository.addFill(params: params);
}
