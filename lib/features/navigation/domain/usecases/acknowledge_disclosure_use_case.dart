import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/places_book.dart';
import '../repositories/places_repository.dart';

@lazySingleton
class AcknowledgeDisclosureUseCase {
  const AcknowledgeDisclosureUseCase({required IPlacesRepository repository})
    : _repository = repository;

  final IPlacesRepository _repository;

  ResultFuture<PlacesBook> call() => _repository.acknowledgeDisclosure();
}
