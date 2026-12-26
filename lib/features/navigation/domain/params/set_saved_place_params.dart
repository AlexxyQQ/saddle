import 'package:freezed_annotation/freezed_annotation.dart';

import '../entities/place.dart';
import '../enums/saved_place_kind.dart';

part 'set_saved_place_params.freezed.dart';

@freezed
abstract class SetSavedPlaceParams with _$SetSavedPlaceParams {
  const factory SetSavedPlaceParams({
    required SavedPlaceKind kind,
    Place? place,
  }) = _SetSavedPlaceParams;
}
