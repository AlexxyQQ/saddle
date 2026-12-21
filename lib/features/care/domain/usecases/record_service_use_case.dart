import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../params/record_service_params.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class RecordServiceUseCase {
  const RecordServiceUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  ResultFuture<void> call({required RecordServiceParams params}) =>
      _repository.recordService(params: params);
}
