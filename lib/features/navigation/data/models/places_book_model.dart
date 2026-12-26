import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/places_book.dart';
import 'place_model.dart';

part 'places_book_model.freezed.dart';
part 'places_book_model.g.dart';

@freezed
abstract class PlacesBookModel with _$PlacesBookModel {
  const PlacesBookModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory PlacesBookModel({
    @Default(<PlaceModel>[]) List<PlaceModel> recents,
    PlaceModel? home,
    PlaceModel? work,
  }) = _PlacesBookModel;

  factory PlacesBookModel.fromJson(Map<String, dynamic> json) =>
      _$PlacesBookModelFromJson(json);

  factory PlacesBookModel.fromEntity(PlacesBook book) => PlacesBookModel(
    recents: [for (final place in book.recents) PlaceModel.fromEntity(place)],
    home: book.home == null ? null : PlaceModel.fromEntity(book.home!),
    work: book.work == null ? null : PlaceModel.fromEntity(book.work!),
  );

  PlacesBook toEntity({required bool disclosed}) => PlacesBook(
    recents: [for (final place in recents) place.toEntity()],
    home: home?.toEntity(),
    work: work?.toEntity(),
    disclosed: disclosed,
  );
}
