import 'package:freezed_annotation/freezed_annotation.dart';

import 'weather_conditions.dart';

part 'weather_report.freezed.dart';

@freezed
abstract class WeatherReport with _$WeatherReport {
  const WeatherReport._();

  const factory WeatherReport({WeatherConditions? conditions, String? place}) =
      _WeatherReport;

  bool get isEmpty => conditions == null && place == null;
}
