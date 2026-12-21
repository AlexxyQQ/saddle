import 'package:freezed_annotation/freezed_annotation.dart';

part 'air_quality_current_model.freezed.dart';
part 'air_quality_current_model.g.dart';

@freezed
abstract class AirQualityCurrentModel with _$AirQualityCurrentModel {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory AirQualityCurrentModel({double? usAqi}) =
      _AirQualityCurrentModel;

  factory AirQualityCurrentModel.fromJson(Map<String, dynamic> json) =>
      _$AirQualityCurrentModelFromJson(json);
}
