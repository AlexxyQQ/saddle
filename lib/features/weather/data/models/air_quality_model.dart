import 'package:freezed_annotation/freezed_annotation.dart';

import 'air_quality_current_model.dart';

part 'air_quality_model.freezed.dart';
part 'air_quality_model.g.dart';

@freezed
abstract class AirQualityModel with _$AirQualityModel {
  const AirQualityModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(explicitToJson: true)
  const factory AirQualityModel({required AirQualityCurrentModel current}) =
      _AirQualityModel;

  factory AirQualityModel.fromJson(Map<String, dynamic> json) =>
      _$AirQualityModelFromJson(json);

  int? get usAqi => current.usAqi?.round();
}
