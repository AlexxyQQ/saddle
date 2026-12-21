import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';

import '../../../../error/app_exception.dart';

extension BleStatusFailure on BleStatus {
  BluetoothFailureReason? get failureReason => switch (this) {
    BleStatus.ready => null,
    BleStatus.unknown ||
    BleStatus.unsupported => BluetoothFailureReason.unsupported,
    BleStatus.unauthorized => BluetoothFailureReason.unauthorized,
    BleStatus.poweredOff => BluetoothFailureReason.poweredOff,
    BleStatus.locationServicesDisabled =>
      BluetoothFailureReason.locationServicesOff,
  };
}
