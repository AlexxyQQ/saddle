import 'package:freezed_annotation/freezed_annotation.dart';

part 'open_meteo_current_model.freezed.dart';
part 'open_meteo_current_model.g.dart';

@freezed
abstract class OpenMeteoCurrentModel with _$OpenMeteoCurrentModel {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory OpenMeteoCurrentModel({
    @JsonKey(name: 'temperature_2m') required double temperature2m,
    required int weatherCode,
    @Default(1) int isDay,
  }) = _OpenMeteoCurrentModel;

  factory OpenMeteoCurrentModel.fromJson(Map<String, dynamic> json) =>
      _$OpenMeteoCurrentModelFromJson(json);
}
