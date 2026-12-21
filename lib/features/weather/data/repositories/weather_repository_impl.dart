import 'package:injectable/injectable.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../domain/entities/weather_conditions.dart';
import '../../domain/entities/weather_report.dart';
import '../../domain/repositories/weather_repository.dart';
import '../data_sources/remote/weather_location_data_source.dart';
import '../data_sources/remote/weather_remote_data_source.dart';

@LazySingleton(as: IWeatherRepository)
class WeatherRepositoryImpl implements IWeatherRepository {
  const WeatherRepositoryImpl({
    required IWeatherRemoteDataSource remote,
    required IWeatherLocationDataSource location,
  }) : _remote = remote,
       _location = location;

  final IWeatherRemoteDataSource _remote;
  final IWeatherLocationDataSource _location;

  @override
  ResultFuture<WeatherReport> current({
    required bool weather,
    required bool place,
  }) => guard(() async {
    if (!weather && !place) {
      return const WeatherReport();
    }
    final here = await _location.currentPosition();
    final conditions = weather
        ? await _conditions(latitude: here.latitude, longitude: here.longitude)
        : null;
    final name = place
        ? await _place(latitude: here.latitude, longitude: here.longitude)
        : null;
    return WeatherReport(conditions: conditions, place: name);
  });

  Future<WeatherConditions> _conditions({
    required double latitude,
    required double longitude,
  }) async {
    final aqi = _aqi(latitude: latitude, longitude: longitude);
    final forecast = await _remote.forecast(
      latitude: latitude,
      longitude: longitude,
    );
    return forecast.toEntity(aqi: await aqi);
  }

  Future<int?> _aqi({
    required double latitude,
    required double longitude,
  }) async {
    try {
      return (await _remote.airQuality(
        latitude: latitude,
        longitude: longitude,
      )).usAqi;
    } on AppException catch (error, stack) {
      AppLogger.warning(
        'Air quality unavailable',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }

  Future<String?> _place({
    required double latitude,
    required double longitude,
  }) async {
    try {
      return await _location.place(latitude: latitude, longitude: longitude);
    } on AppException catch (error, stack) {
      AppLogger.warning(
        'Place name unavailable',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }
}
