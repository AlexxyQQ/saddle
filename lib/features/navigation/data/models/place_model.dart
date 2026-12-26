import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/geo_point.dart';
import '../../domain/entities/place.dart';

part 'place_model.freezed.dart';
part 'place_model.g.dart';

@freezed
abstract class PlaceModel with _$PlaceModel {
  const PlaceModel._();

  const factory PlaceModel({
    required String name,
    required double latitude,
    required double longitude,
    @Default('') String detail,
  }) = _PlaceModel;

  factory PlaceModel.fromJson(Map<String, dynamic> json) =>
      _$PlaceModelFromJson(json);

  factory PlaceModel.fromEntity(Place place) => PlaceModel(
    name: place.name,
    detail: place.detail,
    latitude: place.point.latitude,
    longitude: place.point.longitude,
  );

  Place toEntity() => Place(
    name: name,
    detail: detail,
    point: GeoPoint(latitude: latitude, longitude: longitude),
  );
}
