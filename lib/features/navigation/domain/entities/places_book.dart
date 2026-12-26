import 'package:freezed_annotation/freezed_annotation.dart';

import 'place.dart';

part 'places_book.freezed.dart';

@freezed
abstract class PlacesBook with _$PlacesBook {
  const factory PlacesBook({
    @Default(<Place>[]) List<Place> recents,
    Place? home,
    Place? work,
    @Default(false) bool disclosed,
  }) = _PlacesBook;
}
