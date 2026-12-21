import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/network/dio_api_client.dart';
import 'package:saddle/core/services/vehicle/domain/enums/weather_kind.dart';
import 'package:saddle/features/weather/data/data_sources/remote/open_meteo.dart';
import 'package:saddle/features/weather/data/data_sources/remote/open_meteo_weather_data_source.dart';
import 'package:saddle/features/weather/data/data_sources/remote/weather_location_data_source.dart';
import 'package:saddle/features/weather/data/repositories/weather_repository_impl.dart';
import 'package:saddle/features/weather/domain/entities/weather_conditions.dart';
import 'package:saddle/features/weather/domain/entities/weather_report.dart';

import '../../../core/network/helpers/fake_http_adapter.dart';

class _Location implements IWeatherLocationDataSource {
  AppException? positionError;
  AppException? placeError;
  String? name = 'Indiranagar';
  int placeCalls = 0;

  @override
  Future<({double latitude, double longitude})> currentPosition() async {
    final error = positionError;
    if (error != null) {
      throw error;
    }
    return (latitude: 12.97194, longitude: 77.64083);
  }

  @override
  Future<String?> place({
    required double latitude,
    required double longitude,
  }) async {
    placeCalls++;
    final error = placeError;
    if (error != null) {
      throw error;
    }
    return name;
  }
}

void main() {
  const forecast = {
    'current': {'temperature_2m': 26.6, 'weather_code': 61, 'is_day': 1},
    'hourly': {
      'precipitation_probability': [70, 40],
    },
  };
  const air = {
    'current': {'us_aqi': 84},
  };
  late FakeHttpAdapter adapter;
  late _Location location;
  late WeatherRepositoryImpl repository;

  setUp(() {
    adapter = FakeHttpAdapter((options) async {
      if (options.uri.host == 'api.open-meteo.com') {
        return jsonBody(forecast, 200);
      }
      return jsonBody(air, 200);
    });
    location = _Location();
    repository = WeatherRepositoryImpl(
      remote: OpenMeteoWeatherDataSource(
        client: DioApiClient(dio: Dio()..httpClientAdapter = adapter),
      ),
      location: location,
    );
  });

  test('reads Open-Meteo weather, air quality and the place name', () async {
    final report = (await repository.current(
      weather: true,
      place: true,
    )).toNullable();
    expect(
      report,
      const WeatherReport(
        conditions: WeatherConditions(
          kind: WeatherKind.rain,
          temperatureC: 27,
          rainPercent: 70,
          aqi: 84,
        ),
        place: 'Indiranagar',
      ),
    );
    expect(report?.conditions?.description, 'Rain');
  });

  test('asks Open-Meteo with four decimal coordinates and no key', () async {
    await repository.current(weather: true, place: false);
    final forecastUri = adapter.requests
        .firstWhere((request) => request.uri.host == 'api.open-meteo.com')
        .uri;
    expect(forecastUri.toString(), startsWith(OpenMeteo.forecastUrl));
    expect(forecastUri.queryParameters, {
      'latitude': '12.9719',
      'longitude': '77.6408',
      'current': 'temperature_2m,weather_code,is_day',
      'hourly': 'precipitation_probability',
      'forecast_hours': '1',
      'timezone': 'auto',
    });
    final airUri = adapter.requests
        .firstWhere((request) => request.uri.host != 'api.open-meteo.com')
        .uri;
    expect(airUri.toString(), startsWith(OpenMeteo.airQualityUrl));
    expect(airUri.queryParameters['current'], 'us_aqi');
    expect(location.placeCalls, 0);
  });

  test('missing air quality keeps the weather', () async {
    adapter.handler = (options) async =>
        options.uri.host == 'api.open-meteo.com'
        ? jsonBody(forecast, 200)
        : jsonBody(null, 500);
    final report = (await repository.current(
      weather: true,
      place: false,
    )).toNullable();
    expect(report?.conditions?.aqi, isNull);
    expect(report?.conditions?.temperatureC, 27);
  });

  test('a failed geocoder leaves the place empty', () async {
    location.placeError = const NetworkException();
    final report = (await repository.current(
      weather: false,
      place: true,
    )).toNullable();
    expect(report, const WeatherReport());
    expect(adapter.requests, isEmpty);
  });

  test('no location access is a permission failure', () async {
    location.positionError = const PermissionException();
    final failure = (await repository.current(
      weather: true,
      place: true,
    )).getLeft().toNullable();
    expect(failure?.type, FailureType.permission);
  });

  test('a forecast server error is a failure', () async {
    adapter.handler = (_) async => jsonBody(null, 503);
    final failure = (await repository.current(
      weather: true,
      place: true,
    )).getLeft().toNullable();
    expect(failure?.type, FailureType.server);
  });

  test('nothing asked fetches nothing', () async {
    expect(
      (await repository.current(weather: false, place: false)).toNullable(),
      const WeatherReport(),
    );
    expect(adapter.requests, isEmpty);
  });
}
