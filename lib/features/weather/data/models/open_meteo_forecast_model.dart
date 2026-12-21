import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/enums/weather_kind.dart';
import '../../domain/entities/weather_conditions.dart';
import 'open_meteo_current_model.dart';
import 'open_meteo_hourly_model.dart';

part 'open_meteo_forecast_model.freezed.dart';
part 'open_meteo_forecast_model.g.dart';

@freezed
abstract class OpenMeteoForecastModel with _$OpenMeteoForecastModel {
  const OpenMeteoForecastModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake, explicitToJson: true)
  const factory OpenMeteoForecastModel({
    required OpenMeteoCurrentModel current,
    OpenMeteoHourlyModel? hourly,
  }) = _OpenMeteoForecastModel;

  factory OpenMeteoForecastModel.fromJson(Map<String, dynamic> json) =>
      _$OpenMeteoForecastModelFromJson(json);

  WeatherConditions toEntity({int? aqi}) => WeatherConditions(
    kind: WeatherKind.fromWmo(
      code: current.weatherCode,
      isDay: current.isDay == 1,
    ),
    temperatureC: current.temperature2m.round(),
    rainPercent: (hourly?.precipitationProbability.firstOrNull ?? 0).clamp(
      0,
      100,
    ),
    aqi: aqi,
  );
}
