part of 'vehicle_settings_bloc.dart';

sealed class VehicleSettingsEvent extends Equatable {
  const VehicleSettingsEvent();

  @override
  List<Object?> get props => [];
}

final class VehicleSettingsStarted extends VehicleSettingsEvent {
  const VehicleSettingsStarted();
}

sealed class VehicleSettingsEditEvent extends VehicleSettingsEvent {
  const VehicleSettingsEditEvent();
}

final class VehicleSettingsModelPicked extends VehicleSettingsEditEvent {
  const VehicleSettingsModelPicked(this.model);

  final VehicleModel? model;

  @override
  List<Object?> get props => [model];
}

final class VehicleSettingsRiderNameChanged extends VehicleSettingsEditEvent {
  const VehicleSettingsRiderNameChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsLineOneChanged extends VehicleSettingsEditEvent {
  const VehicleSettingsLineOneChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsLineTwoChanged extends VehicleSettingsEditEvent {
  const VehicleSettingsLineTwoChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsOverspeedToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsOverspeedToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsOverspeedChanged extends VehicleSettingsEditEvent {
  const VehicleSettingsOverspeedChanged(this.kmh);

  final int kmh;

  @override
  List<Object?> get props => [kmh];
}

final class VehicleSettingsWeatherToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsWeatherToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsPlaceToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsPlaceToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsTurnsToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsTurnsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsCallerToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsCallerToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsCallButtonsToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsCallButtonsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsRejectSmsToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsRejectSmsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsRejectMessageChanged
    extends VehicleSettingsEditEvent {
  const VehicleSettingsRejectMessageChanged(this.value);

  final String value;

  @override
  List<Object?> get props => [value];
}

final class VehicleSettingsNativeMusicToggled extends VehicleSettingsEditEvent {
  const VehicleSettingsNativeMusicToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsMessageCountsToggled
    extends VehicleSettingsEditEvent {
  const VehicleSettingsMessageCountsToggled(this.enabled);

  final bool enabled;

  @override
  List<Object?> get props => [enabled];
}

final class VehicleSettingsSendRequested extends VehicleSettingsEvent {
  const VehicleSettingsSendRequested();
}

final class VehicleSettingsPinnedDisplayChanged
    extends VehicleSettingsEditEvent {
  const VehicleSettingsPinnedDisplayChanged(this.pin);

  final DisplayPin pin;

  @override
  List<Object?> get props => [pin];
}
