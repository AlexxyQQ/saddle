import '../../../domain/entities/places_book.dart';

abstract interface class IPlacesLocalDataSource {
  PlacesBook read();

  Future<void> write({required PlacesBook book});

  Future<void> markDisclosed();
}
