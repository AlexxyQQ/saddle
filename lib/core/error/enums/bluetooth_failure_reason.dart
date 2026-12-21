import '../../../config/constants/gen/locale_keys.g.dart';

enum BluetoothFailureReason {
  unsupported,
  unauthorized,
  poweredOff,
  locationServicesOff,
  deviceNotFound,
  connectionFailed,
  incompatible;

  String get messageKey => switch (this) {
    unsupported => LocaleKeys.common_errors_bluetooth_unsupported,
    unauthorized => LocaleKeys.common_errors_bluetooth_unauthorized,
    poweredOff => LocaleKeys.common_errors_bluetooth_poweredOff,
    locationServicesOff =>
      LocaleKeys.common_errors_bluetooth_locationServicesOff,
    deviceNotFound => LocaleKeys.common_errors_bluetooth_deviceNotFound,
    connectionFailed => LocaleKeys.common_errors_bluetooth_connectionFailed,
    incompatible => LocaleKeys.common_errors_bluetooth_incompatible,
  };
}
