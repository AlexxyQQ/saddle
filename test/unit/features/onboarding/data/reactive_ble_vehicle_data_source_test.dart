import 'dart:async';

import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/data/connected_devices_source.dart';
import 'package:saddle/core/services/vehicle/data/helpers/smart_xonnect_protocol.dart';
import 'package:saddle/features/onboarding/data/data_sources/remote/reactive_ble_vehicle_data_source.dart';

class _MockBle extends Mock implements FlutterReactiveBle {}

class _MockConnectedDevices extends Mock implements ConnectedDevicesSource {}

class _MockService extends Mock implements Service {}

class _MockCharacteristic extends Mock implements Characteristic {}

void main() {
  late _MockBle ble;
  late _MockConnectedDevices connectedDevices;
  late ReactiveBleVehicleDataSource source;

  setUp(() {
    ble = _MockBle();
    connectedDevices = _MockConnectedDevices();
    source = ReactiveBleVehicleDataSource(
      ble: ble,
      connectedDevices: connectedDevices,
    );
    when(
      () => ble.statusStream,
    ).thenAnswer((_) => Stream.value(BleStatus.ready));
    when(() => ble.status).thenReturn(BleStatus.ready);
  });

  Service writableService() {
    final characteristic = _MockCharacteristic();
    when(() => characteristic.id).thenReturn(SmartXonnectProtocol.write);
    when(() => characteristic.isWritableWithResponse).thenReturn(true);
    when(() => characteristic.isWritableWithoutResponse).thenReturn(true);
    final service = _MockService();
    when(() => service.id).thenReturn(SmartXonnectProtocol.service);
    when(() => service.characteristics).thenReturn([characteristic]);
    return service;
  }

  test('concurrent connect keeps only the latest connection alive', () async {
    final first = StreamController<ConnectionStateUpdate>.broadcast();
    final second = StreamController<ConnectionStateUpdate>.broadcast();
    when(
      () => ble.connectToDevice(
        id: 'device-1',
        connectionTimeout: any(named: 'connectionTimeout'),
      ),
    ).thenAnswer((_) => first.stream);
    when(
      () => ble.connectToDevice(
        id: 'device-2',
        connectionTimeout: any(named: 'connectionTimeout'),
      ),
    ).thenAnswer((_) => second.stream);
    when(
      () => ble.requestMtu(
        deviceId: any(named: 'deviceId'),
        mtu: any(named: 'mtu'),
      ),
    ).thenAnswer((_) async => SmartXonnectProtocol.mtu);
    when(() => ble.discoverAllServices(any())).thenAnswer((_) async {});
    when(
      () => ble.getDiscoveredServices('device-2'),
    ).thenAnswer((_) async => [writableService()]);

    final connectFirst = source.connect(vehicleId: 'device-1');
    final firstResult = expectLater(
      connectFirst,
      throwsA(
        isA<BluetoothException>().having(
          (e) => e.reason,
          'reason',
          BluetoothFailureReason.connectionFailed,
        ),
      ),
    );
    await pumpEventQueue();
    final connectSecond = source.connect(vehicleId: 'device-2');
    await pumpEventQueue();

    expect(first.hasListener, isFalse);
    expect(second.hasListener, isTrue);

    second.add(
      const ConnectionStateUpdate(
        deviceId: 'device-2',
        connectionState: DeviceConnectionState.connected,
        failure: null,
      ),
    );
    await Future.wait([firstResult, connectSecond]);

    expect(second.hasListener, isTrue);
    await source.disconnect();
    expect(second.hasListener, isFalse);
    await first.close();
    await second.close();
  });
}
