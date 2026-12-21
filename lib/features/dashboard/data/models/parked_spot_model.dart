import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/parked_spot.dart';

part 'parked_spot_model.freezed.dart';
part 'parked_spot_model.g.dart';

@freezed
abstract class ParkedSpotModel with _$ParkedSpotModel {
  const ParkedSpotModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory ParkedSpotModel({
    required double latitude,
    required double longitude,
    required DateTime parkedAt,
    String? place,
  }) = _ParkedSpotModel;

  factory ParkedSpotModel.fromJson(Map<String, dynamic> json) =>
      _$ParkedSpotModelFromJson(json);

  factory ParkedSpotModel.fromEntity({required ParkedSpot spot}) =>
      ParkedSpotModel(
        latitude: spot.latitude,
        longitude: spot.longitude,
        parkedAt: spot.parkedAt,
        place: spot.place,
      );

  ParkedSpot toEntity() => ParkedSpot(
    latitude: latitude,
    longitude: longitude,
    parkedAt: parkedAt,
    place: place,
  );
}
