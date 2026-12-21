import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/care_record.dart';
import '../repositories/care_repository.dart';

@lazySingleton
class SaveCareRecordUseCase {
  const SaveCareRecordUseCase({required ICareRepository repository})
    : _repository = repository;

  final ICareRepository _repository;

  ResultFuture<void> call({required CareRecord record}) =>
      _repository.saveRecord(record: record);
}
