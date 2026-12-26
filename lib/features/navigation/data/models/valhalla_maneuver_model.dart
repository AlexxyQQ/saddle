import 'package:freezed_annotation/freezed_annotation.dart';

part 'valhalla_maneuver_model.freezed.dart';
part 'valhalla_maneuver_model.g.dart';

@freezed
abstract class ValhallaManeuverModel with _$ValhallaManeuverModel {
  const factory ValhallaManeuverModel({
    required int type,
    @JsonKey(name: 'length') required double lengthKm,
    @JsonKey(name: 'time') required double timeS,
    @JsonKey(name: 'begin_shape_index') required int beginShapeIndex,
    @JsonKey(name: 'end_shape_index') required int endShapeIndex,
    @Default('') String instruction,
  }) = _ValhallaManeuverModel;

  factory ValhallaManeuverModel.fromJson(Map<String, dynamic> json) =>
      _$ValhallaManeuverModelFromJson(json);
}
