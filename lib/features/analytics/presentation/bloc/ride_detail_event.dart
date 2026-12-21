part of 'ride_detail_bloc.dart';

sealed class RideDetailEvent extends Equatable {
  const RideDetailEvent();

  @override
  List<Object?> get props => [];
}

final class RideDetailStarted extends RideDetailEvent {
  const RideDetailStarted(this.id);

  final int id;

  @override
  List<Object?> get props => [id];
}

final class RideDetailRenamed extends RideDetailEvent {
  const RideDetailRenamed(this.name);

  final String name;

  @override
  List<Object?> get props => [name];
}

final class RideDetailStarToggled extends RideDetailEvent {
  const RideDetailStarToggled();
}

final class RideDetailDeleted extends RideDetailEvent {
  const RideDetailDeleted();
}
