part of 'vehicle_status_bloc.dart';

sealed class VehicleStatusEvent extends Equatable {
  const VehicleStatusEvent();

  @override
  List<Object?> get props => [];
}

final class VehicleStatusStarted extends VehicleStatusEvent {
  const VehicleStatusStarted();
}

final class VehicleStatusSessionReset extends VehicleStatusEvent {
  const VehicleStatusSessionReset();
}
