import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/places_book.dart';
import '../params/set_saved_place_params.dart';
import '../repositories/places_repository.dart';

@lazySingleton
class SetSavedPlaceUseCase {
  const SetSavedPlaceUseCase({required IPlacesRepository repository})
    : _repository = repository;

  final IPlacesRepository _repository;

  ResultFuture<PlacesBook> call({required SetSavedPlaceParams params}) =>
      _repository.setSaved(params: params);
}
