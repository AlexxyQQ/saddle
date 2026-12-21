import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../../weather/domain/entities/weather_report.dart';
import '../enums/dashboard_weather_status.dart';
import '../enums/weather_kind_content.dart';

part 'dashboard_weather_state.freezed.dart';

@freezed
abstract class DashboardWeatherState with _$DashboardWeatherState {
  const DashboardWeatherState._();

  const factory DashboardWeatherState({
    @Default(DashboardWeatherStatus.loading) DashboardWeatherStatus status,
    WeatherReport? report,
    Failure? failure,
  }) = _DashboardWeatherState;

  String get title =>
      report?.conditions?.kind.title ??
      LocaleKeys.features_dashboard_weather_title.tr();

  String get temperature {
    final value = report?.conditions?.temperatureC;
    return value == null
        ? LocaleKeys.features_dashboard_dash.tr()
        : LocaleKeys.features_dashboard_weather_temperature.tr(
            args: ['$value'],
          );
  }

  IconData get icon => report?.conditions?.kind.icon ?? Icons.cloud_outlined;

  String get detail => switch (status) {
    DashboardWeatherStatus.loading =>
      LocaleKeys.features_dashboard_weather_loading.tr(),
    DashboardWeatherStatus.empty =>
      LocaleKeys.features_dashboard_weather_empty.tr(),
    DashboardWeatherStatus.failure =>
      failure?.displayText ?? LocaleKeys.common_errors_somethingWentWrong.tr(),
    DashboardWeatherStatus.ready => [
      if (report?.conditions?.aqi case final aqi?)
        LocaleKeys.features_dashboard_weather_aqi.tr(args: ['$aqi']),
      if (report?.place case final place? when place.trim().isNotEmpty) place,
    ].join(' · '),
  };
}
