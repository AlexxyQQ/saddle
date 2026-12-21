part of 'garage_bloc.dart';

sealed class GarageEvent extends Equatable {
  const GarageEvent();

  @override
  List<Object?> get props => [];
}

final class GarageStarted extends GarageEvent {
  const GarageStarted();
}

final class GarageProfileSaveRequested extends GarageEvent {
  const GarageProfileSaveRequested(this.address, this.profile);

  final String address;
  final VehicleProfile profile;

  @override
  List<Object?> get props => [address, profile];
}

sealed class GarageMutation extends GarageEvent {
  const GarageMutation();
}

final class GarageBikeSelected extends GarageMutation {
  const GarageBikeSelected(this.address);

  final String address;

  @override
  List<Object?> get props => [address];
}

final class GarageBikeRenamed extends GarageMutation {
  const GarageBikeRenamed(this.address, this.name);

  final String address;
  final String name;

  @override
  List<Object?> get props => [address, name];
}

final class GarageBikeRemoved extends GarageMutation {
  const GarageBikeRemoved(this.address);

  final String address;

  @override
  List<Object?> get props => [address];
}
