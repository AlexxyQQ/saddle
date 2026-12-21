import '../../../../core/error/typedef.dart';
import '../entities/weather_report.dart';

abstract interface class IWeatherRepository {
  ResultFuture<WeatherReport> current({
    required bool weather,
    required bool place,
  });
}
