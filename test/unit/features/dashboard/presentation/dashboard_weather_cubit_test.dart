import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/enums/weather_kind.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_weather_cubit.dart';
import 'package:saddle/features/dashboard/presentation/enums/dashboard_weather_status.dart';
import 'package:saddle/features/weather/domain/entities/weather_conditions.dart';
import 'package:saddle/features/weather/domain/entities/weather_report.dart';
import 'package:saddle/features/weather/domain/usecases/get_weather_report_use_case.dart';

import '../../../../widget/helpers/test_app.dart';

class _GetWeather extends Mock implements GetWeatherReportUseCase {}

void main() {
  setUpAll(loadTestTranslations);
  const report = WeatherReport(
    conditions: WeatherConditions(
      kind: WeatherKind.cloudy,
      temperatureC: 27,
      aqi: 84,
    ),
    place: 'Indiranagar',
  );
  const failure = Failure(
    messageKey: 'error.key',
    type: FailureType.permission,
  );
  late _GetWeather getWeather;
  setUp(() {
    getWeather = _GetWeather();
    when(
      () => getWeather(weather: true, place: true),
    ).thenAnswer((_) async => const Right(report));
  });

  DashboardWeatherCubit build() =>
      DashboardWeatherCubit(getWeatherReport: getWeather);

  blocTest<DashboardWeatherCubit, DashboardWeatherState>(
    'loads the weather, air quality and place',
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => const [
      DashboardWeatherState(),
      DashboardWeatherState(
        status: DashboardWeatherStatus.ready,
        report: report,
      ),
    ],
  );

  blocTest<DashboardWeatherCubit, DashboardWeatherState>(
    'an empty report is the empty state',
    build: build,
    setUp: () => when(
      () => getWeather(weather: true, place: true),
    ).thenAnswer((_) async => const Right(WeatherReport())),
    act: (cubit) => cubit.load(),
    expect: () => const [
      DashboardWeatherState(),
      DashboardWeatherState(
        status: DashboardWeatherStatus.empty,
        report: WeatherReport(),
      ),
    ],
  );

  blocTest<DashboardWeatherCubit, DashboardWeatherState>(
    'a failure can be retried',
    build: build,
    setUp: () => when(
      () => getWeather(weather: true, place: true),
    ).thenAnswer((_) async => const Left(failure)),
    act: (cubit) async {
      await cubit.load();
      when(
        () => getWeather(weather: true, place: true),
      ).thenAnswer((_) async => const Right(report));
      await cubit.load();
    },
    expect: () => const [
      DashboardWeatherState(),
      DashboardWeatherState(
        status: DashboardWeatherStatus.failure,
        failure: failure,
      ),
      DashboardWeatherState(),
      DashboardWeatherState(
        status: DashboardWeatherStatus.ready,
        report: report,
      ),
    ],
  );

  test('the ready state reads as card text', () {
    const state = DashboardWeatherState(
      status: DashboardWeatherStatus.ready,
      report: report,
    );
    expect(state.title, 'Cloudy');
    expect(state.temperature, '27°C');
    expect(state.detail, 'AQI 84 · Indiranagar');
    expect(state.icon, Icons.cloud_outlined);
    expect(state.status.canRetry, isFalse);
  });

  test('loading and failure states have their own text', () {
    expect(const DashboardWeatherState().detail, 'Loading weather');
    expect(const DashboardWeatherState().temperature, '—');
    const failed = DashboardWeatherState(
      status: DashboardWeatherStatus.failure,
      failure: failure,
    );
    expect(failed.status.canRetry, isTrue);
    expect(failed.detail, isNotEmpty);
  });
}
