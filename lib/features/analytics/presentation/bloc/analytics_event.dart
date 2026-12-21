part of 'analytics_bloc.dart';

sealed class AnalyticsEvent extends Equatable {
  const AnalyticsEvent();

  @override
  List<Object?> get props => [];
}

final class AnalyticsStarted extends AnalyticsEvent {
  const AnalyticsStarted();
}

final class AnalyticsPeriodChanged extends AnalyticsEvent {
  const AnalyticsPeriodChanged(this.period);

  final RidePeriod period;

  @override
  List<Object?> get props => [period];
}
