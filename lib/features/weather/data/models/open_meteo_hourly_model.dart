import 'package:freezed_annotation/freezed_annotation.dart';

part 'open_meteo_hourly_model.freezed.dart';
part 'open_meteo_hourly_model.g.dart';

@freezed
abstract class OpenMeteoHourlyModel with _$OpenMeteoHourlyModel {
  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory OpenMeteoHourlyModel({
    @Default(<int?>[]) List<int?> precipitationProbability,
  }) = _OpenMeteoHourlyModel;

  factory OpenMeteoHourlyModel.fromJson(Map<String, dynamic> json) =>
      _$OpenMeteoHourlyModelFromJson(json);
}
