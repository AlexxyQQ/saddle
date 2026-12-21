part of 'ride_actions_bloc.dart';

sealed class RideActionsEvent extends Equatable {
  const RideActionsEvent();

  @override
  List<Object?> get props => [];
}

final class RideActionsStarted extends RideActionsEvent {
  const RideActionsStarted();
}

final class RideActionsRecordRidesChanged extends RideActionsEvent {
  const RideActionsRecordRidesChanged(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class RideActionsExportRequested extends RideActionsEvent {
  const RideActionsExportRequested();
}

final class RideActionsSamplesAdded extends RideActionsEvent {
  const RideActionsSamplesAdded();
}

final class RideActionsSamplesRemoved extends RideActionsEvent {
  const RideActionsSamplesRemoved();
}
