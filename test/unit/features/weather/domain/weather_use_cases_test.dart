import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/weather/domain/entities/weather_report.dart';
import 'package:saddle/features/weather/domain/repositories/weather_repository.dart';
import 'package:saddle/features/weather/domain/services/weather_display_sync.dart';
import 'package:saddle/features/weather/domain/usecases/get_weather_report_use_case.dart';
import 'package:saddle/features/weather/domain/usecases/start_weather_display_sync_use_case.dart';

class _Repository extends Mock implements IWeatherRepository {}

class _Sync extends Mock implements IWeatherDisplaySync {}

void main() {
  test('getting the report forwards what to fetch', () async {
    final repository = _Repository();
    when(
      () => repository.current(weather: true, place: false),
    ).thenAnswer((_) async => const Right(WeatherReport(place: 'Patan')));
    final result = await GetWeatherReportUseCase(repository: repository)(
      weather: true,
      place: false,
    );
    expect(result.toNullable(), const WeatherReport(place: 'Patan'));
  });

  test('starting the display sync starts the service', () {
    final sync = _Sync();
    StartWeatherDisplaySyncUseCase(sync: sync)();
    verify(sync.start).called(1);
  });
}
