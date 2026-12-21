import 'package:injectable/injectable.dart';

import '../../../../../core/network/api_client.dart';
import '../../models/air_quality_model.dart';
import '../../models/open_meteo_forecast_model.dart';
import 'open_meteo.dart';
import 'weather_remote_data_source.dart';

@LazySingleton(as: IWeatherRemoteDataSource)
class OpenMeteoWeatherDataSource implements IWeatherRemoteDataSource {
  const OpenMeteoWeatherDataSource({
    @Named(OpenMeteo.client) required IApiClient client,
  }) : _client = client;

  final IApiClient _client;

  @override
  Future<OpenMeteoForecastModel> forecast({
    required double latitude,
    required double longitude,
  }) => _client.get(
    OpenMeteo.forecastUrl,
    query: {
      'latitude': OpenMeteo.coordinate(value: latitude),
      'longitude': OpenMeteo.coordinate(value: longitude),
      'current': 'temperature_2m,weather_code,is_day',
      'hourly': 'precipitation_probability',
      'forecast_hours': 1,
      'timezone': 'auto',
    },
    decode: (json) => OpenMeteoForecastModel.fromJson(Decoders.object(json)),
  );

  @override
  Future<AirQualityModel> airQuality({
    required double latitude,
    required double longitude,
  }) => _client.get(
    OpenMeteo.airQualityUrl,
    query: {
      'latitude': OpenMeteo.coordinate(value: latitude),
      'longitude': OpenMeteo.coordinate(value: longitude),
      'current': 'us_aqi',
    },
    decode: (json) => AirQualityModel.fromJson(Decoders.object(json)),
  );
}
