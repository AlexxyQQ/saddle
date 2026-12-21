import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/enums/weather_kind.dart';

part 'weather_conditions.freezed.dart';

@freezed
abstract class WeatherConditions with _$WeatherConditions {
  const WeatherConditions._();

  const factory WeatherConditions({
    required WeatherKind kind,
    required int temperatureC,
    @Default(0) int rainPercent,
    int? aqi,
  }) = _WeatherConditions;

  String get description => kind.description;
}
