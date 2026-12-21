import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/period_stats.dart';
import '../../domain/entities/ride_record.dart';
import '../../domain/enums/ride_period.dart';
import '../../domain/helpers/ride_math.dart';
import '../../domain/helpers/ride_zone.dart';
import '../enums/analytics_view_status.dart';

part 'analytics_state.freezed.dart';

@freezed
abstract class AnalyticsState with _$AnalyticsState {
  const AnalyticsState._();

  const factory AnalyticsState({
    @Default(AnalyticsViewStatus.loading) AnalyticsViewStatus status,
    @Default(<RideRecord>[]) List<RideRecord> rides,
    @Default(RidePeriod.week) RidePeriod period,
    Failure? failure,
    @Default('en_GB') String locale,
    @Default(RideZone.local) RideZone zone,
    @Default(DateTime.now) DateTime Function() now,
  }) = _AnalyticsState;

  String? get errorText => failure?.displayText;

  bool get isEmpty => rides.isEmpty;

  DateTime get today => zone.today(now: now());

  PeriodStats get stats =>
      RideMath.stats(all: rides, period: period, today: today, zone: zone);
}
