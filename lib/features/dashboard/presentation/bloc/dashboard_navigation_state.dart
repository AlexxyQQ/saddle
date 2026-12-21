import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../config/constants/gen/locale_keys.g.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../enums/dashboard_navigation_status.dart';
import '../enums/maneuver_content.dart';

part 'dashboard_navigation_state.freezed.dart';

@freezed
abstract class DashboardNavigationState with _$DashboardNavigationState {
  const DashboardNavigationState._();

  const factory DashboardNavigationState({
    @Default(DashboardNavigationStatus.loading)
    DashboardNavigationStatus status,
    NavStep? step,
    Failure? failure,
  }) = _DashboardNavigationState;

  static String meters({required int value}) => value < 1000
      ? LocaleKeys.features_dashboard_navigation_meters.tr(args: ['$value'])
      : LocaleKeys.features_dashboard_navigation_kilometers.tr(
          args: [(value / 1000).toStringAsFixed(1)],
        );

  IconData get icon => step?.maneuver.icon ?? Icons.assistant_navigation;

  String get title =>
      step?.maneuver.title ??
      LocaleKeys.features_dashboard_navigation_title.tr();

  String get distance {
    final value = step?.distanceToTurnM;
    return value == null
        ? LocaleKeys.features_dashboard_dash.tr()
        : meters(value: value);
  }

  String get eta {
    final minutes = (step?.etaSeconds ?? 0) ~/ 60;
    return minutes >= 60
        ? LocaleKeys.features_dashboard_navigation_etaHours.tr(
            args: ['${minutes ~/ 60}', '${minutes % 60}'],
          )
        : LocaleKeys.features_dashboard_navigation_eta.tr(args: ['$minutes']);
  }

  String get remaining => LocaleKeys.features_dashboard_navigation_remaining.tr(
    args: [meters(value: step?.distanceLeftM ?? 0)],
  );

  String get detail => switch (status) {
    DashboardNavigationStatus.loading =>
      LocaleKeys.features_dashboard_navigation_loading.tr(),
    DashboardNavigationStatus.idle => '',
    DashboardNavigationStatus.failure =>
      failure?.displayText ?? LocaleKeys.common_errors_somethingWentWrong.tr(),
    DashboardNavigationStatus.active => [
      if (step?.instruction case final instruction?
          when instruction.trim().isNotEmpty)
        instruction,
      eta,
      remaining,
    ].join(' · '),
  };
}
