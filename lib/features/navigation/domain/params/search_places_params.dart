import 'package:freezed_annotation/freezed_annotation.dart';

part 'search_places_params.freezed.dart';

@freezed
abstract class SearchPlacesParams with _$SearchPlacesParams {
  const factory SearchPlacesParams({
    required String query,
    required String languageCode,
  }) = _SearchPlacesParams;
}
