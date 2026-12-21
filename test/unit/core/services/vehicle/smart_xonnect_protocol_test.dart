import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/data/helpers/ble_status_failure.dart';
import 'package:saddle/core/services/vehicle/data/helpers/smart_xonnect_protocol.dart';

void main() {
  group('cluster name filter', () {
    test('accepts names that contain TVS in any case', () {
      for (final name in ['TVSBT01', 'tvs display', 'My Tvs Display']) {
        expect(SmartXonnectProtocol.isClusterName(name: name), isTrue);
      }
    });

    test('rejects TVS head-up displays and other devices', () {
      for (final name in ['TVS HUD', 'tvs-hud-2', 'Galaxy Buds', '']) {
        expect(SmartXonnectProtocol.isClusterName(name: name), isFalse);
      }
    });
  });

  test('uses the SmartXonnect GATT layout', () {
    expect(
      SmartXonnectProtocol.service,
      Uuid.parse('5456534D-5647-5341-5342-454E544F5251'),
    );
    expect(
      SmartXonnectProtocol.sameId(
        a: SmartXonnectProtocol.write,
        b: Uuid.parse('5352'),
      ),
      isTrue,
    );
    expect(
      SmartXonnectProtocol.sameId(
        a: SmartXonnectProtocol.notify,
        b: Uuid.parse('5354'),
      ),
      isTrue,
    );
    expect(SmartXonnectProtocol.mtu, 512);
  });

  test('maps every Bluetooth status that blocks a scan to a reason', () {
    expect(BleStatus.ready.failureReason, isNull);
    expect(
      BleStatus.poweredOff.failureReason,
      BluetoothFailureReason.poweredOff,
    );
    expect(
      BleStatus.unauthorized.failureReason,
      BluetoothFailureReason.unauthorized,
    );
    expect(
      BleStatus.locationServicesDisabled.failureReason,
      BluetoothFailureReason.locationServicesOff,
    );
    expect(
      BleStatus.unsupported.failureReason,
      BluetoothFailureReason.unsupported,
    );
  });
}
