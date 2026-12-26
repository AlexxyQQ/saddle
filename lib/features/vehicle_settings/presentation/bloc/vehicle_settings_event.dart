part of 'vehicle_settings_bloc.dart';

sealed class VehicleSettingsEvent extends Equatable {
  const VehicleSettingsEvent();

  @override
  List<Object?> get props => [];
}

final class VehicleSettingsStarted extends VehicleSettingsEvent {
  const VehicleSettingsStarted();
}

final class VehicleSettingsModelPicked extends VehicleSettingsEvent {
  const VehicleSettingsModelPicked(this.model);

  final VehicleModel? model;

  @override
  List<Object?> get props => [model];
}

final class VehicleSettingsRiderNameChanged extends VehicleSettingsEvent {
  const VehicleSettingsRiderNameChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsLineOneChanged extends VehicleSettingsEvent {
  const VehicleSettingsLineOneChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsLineTwoChanged extends VehicleSettingsEvent {
  const VehicleSettingsLineTwoChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsOverspeedToggled extends VehicleSettingsEvent {
  const VehicleSettingsOverspeedToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsOverspeedChanged extends VehicleSettingsEvent {
  const VehicleSettingsOverspeedChanged(this.kmh);

  final int kmh;

  @override
  List<Object?> get props => [kmh];
}

final class VehicleSettingsWeatherToggled extends VehicleSettingsEvent {
  const VehicleSettingsWeatherToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsPlaceToggled extends VehicleSettingsEvent {
  const VehicleSettingsPlaceToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsTurnsToggled extends VehicleSettingsEvent {
  const VehicleSettingsTurnsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsCallerToggled extends VehicleSettingsEvent {
  const VehicleSettingsCallerToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsCallButtonsToggled extends VehicleSettingsEvent {
  const VehicleSettingsCallButtonsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsRejectSmsToggled extends VehicleSettingsEvent {
  const VehicleSettingsRejectSmsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsRejectMessageChanged extends VehicleSettingsEvent {
  const VehicleSettingsRejectMessageChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsNativeMusicToggled extends VehicleSettingsEvent {
  const VehicleSettingsNativeMusicToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsMessageCountsToggled extends VehicleSettingsEvent {
  const VehicleSettingsMessageCountsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsSendRequested extends VehicleSettingsEvent {
  const VehicleSettingsSendRequested();
}

final class VehicleSettingsPinnedDisplayChanged extends VehicleSettingsEvent {
  const VehicleSettingsPinnedDisplayChanged(this.pin);

  final DisplayPin pin;

  @override
  List<Object?> get props => [pin];
}
