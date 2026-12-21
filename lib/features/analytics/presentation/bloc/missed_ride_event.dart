part of 'missed_ride_bloc.dart';

sealed class MissedRideEvent extends Equatable {
  const MissedRideEvent();

  @override
  List<Object?> get props => [];
}

final class MissedRideStarted extends MissedRideEvent {
  const MissedRideStarted();
}

final class MissedRidePrompted extends MissedRideEvent {
  const MissedRidePrompted(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class MissedRideSaved extends MissedRideEvent {
  const MissedRideSaved(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class MissedRideDiscarded extends MissedRideEvent {
  const MissedRideDiscarded(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}
