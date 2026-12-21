import '../../models/air_quality_model.dart';
import '../../models/open_meteo_forecast_model.dart';

abstract interface class IWeatherRemoteDataSource {
  Future<OpenMeteoForecastModel> forecast({
    required double latitude,
    required double longitude,
  });

  Future<AirQualityModel> airQuality({
    required double latitude,
    required double longitude,
  });
}
