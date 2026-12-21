import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/weather_report.dart';
import '../repositories/weather_repository.dart';

@lazySingleton
class GetWeatherReportUseCase {
  const GetWeatherReportUseCase({required IWeatherRepository repository})
    : _repository = repository;

  final IWeatherRepository _repository;

  ResultFuture<WeatherReport> call({
    required bool weather,
    required bool place,
  }) => _repository.current(weather: weather, place: place);
}
