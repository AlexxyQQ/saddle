part of 'dashboard_bloc.dart';

sealed class DashboardEvent extends Equatable {
  const DashboardEvent();
  @override
  List<Object?> get props => [];
}

final class DashboardStarted extends DashboardEvent {
  const DashboardStarted();
}

final class DashboardConnectionToggled extends DashboardEvent {
  const DashboardConnectionToggled({this.connectOnly = false});
  final bool connectOnly;
  @override
  List<Object?> get props => [connectOnly];
}

final class _ParkingRequested extends DashboardEvent {
  const _ParkingRequested();
}

final class _RangeSettled extends DashboardEvent {
  const _RangeSettled();
}
