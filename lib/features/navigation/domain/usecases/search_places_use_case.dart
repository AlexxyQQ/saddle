import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/place.dart';
import '../params/search_places_params.dart';
import '../repositories/navigation_repository.dart';

@lazySingleton
class SearchPlacesUseCase {
  const SearchPlacesUseCase({required INavigationRepository repository})
    : _repository = repository;

  final INavigationRepository _repository;

  ResultFuture<List<Place>> call({required SearchPlacesParams params}) =>
      _repository.searchPlaces(params: params);
}
