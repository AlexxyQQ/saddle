import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class DeleteFillUseCase {
  const DeleteFillUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  ResultFuture<void> call({required int id}) => _repository.deleteFill(id: id);
}
