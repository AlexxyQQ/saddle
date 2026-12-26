import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/place.dart';
import '../entities/places_book.dart';
import '../repositories/places_repository.dart';

@lazySingleton
class ForgetPlaceUseCase {
  const ForgetPlaceUseCase({required IPlacesRepository repository})
    : _repository = repository;

  final IPlacesRepository _repository;

  ResultFuture<PlacesBook> call({required Place place}) =>
      _repository.forget(place: place);
}
