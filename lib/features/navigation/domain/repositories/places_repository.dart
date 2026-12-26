import '../../../../core/error/typedef.dart';
import '../entities/place.dart';
import '../entities/places_book.dart';
import '../params/set_saved_place_params.dart';

abstract interface class IPlacesRepository {
  ResultFuture<PlacesBook> book();

  ResultFuture<PlacesBook> remember({required Place place});

  ResultFuture<PlacesBook> forget({required Place place});

  ResultFuture<PlacesBook> setSaved({required SetSavedPlaceParams params});

  ResultFuture<PlacesBook> acknowledgeDisclosure();
}
