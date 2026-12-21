import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/data/garage_display_code_sync.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';

class _Link extends Mock implements IVehicleLink {}

class _Store extends Mock implements IGarageStore {}

void main() {
  late StreamController<VehicleTelemetry> telemetry;
  late _Link link;
  late _Store store;
  late GarageDisplayCodeSync sync;

  Garage garage({int? code}) => Garage(
    bikes: [
      GarageBike(
        address: 'AA:01',
        name: 'Comet',
        added: DateTime.utc(2025),
        displayCode: code,
      ),
    ],
    selectedAddress: 'AA:01',
  );

  setUp(() {
    telemetry = StreamController<VehicleTelemetry>.broadcast();
    link = _Link();
    store = _Store();
    when(() => link.telemetry).thenAnswer((_) => telemetry.stream);
    when(() => store.current).thenReturn(garage());
    when(
      () => store.setDisplayCode(
        address: any(named: 'address'),
        code: any(named: 'code'),
      ),
    ).thenAnswer((_) async {});
    sync = GarageDisplayCodeSync(link: link, garage: store);
  });

  tearDown(() async {
    await sync.stop();
    await telemetry.close();
  });

  Future<void> emit(VehicleTelemetry value) async {
    telemetry.add(value);
    await pumpEventQueue();
  }

  test('saves a new display code on the selected scooter', () async {
    sync.start();
    await emit(const VehicleTelemetry(vehicleModelCode: 0x27));
    verify(() => store.setDisplayCode(address: 'AA:01', code: 0x27)).called(1);
  });

  test('skips frames without a code and codes already saved', () async {
    when(() => store.current).thenReturn(garage(code: 0x27));
    sync.start();
    await emit(const VehicleTelemetry(speedKmh: 30));
    await emit(const VehicleTelemetry(vehicleModelCode: 0x27));
    verifyNever(
      () => store.setDisplayCode(
        address: any(named: 'address'),
        code: any(named: 'code'),
      ),
    );
  });

  test('skips codes while no scooter is selected', () async {
    when(() => store.current).thenReturn(const Garage());
    sync.start();
    await emit(const VehicleTelemetry(vehicleModelCode: 0x27));
    verifyNever(
      () => store.setDisplayCode(
        address: any(named: 'address'),
        code: any(named: 'code'),
      ),
    );
  });

  test('a failed save is logged and the sync keeps running', () async {
    when(
      () => store.setDisplayCode(
        address: any(named: 'address'),
        code: any(named: 'code'),
      ),
    ).thenThrow(const StorageException(debugMessage: 'write failed'));
    sync.start();
    await emit(const VehicleTelemetry(vehicleModelCode: 0x27));
    await emit(const VehicleTelemetry(vehicleModelCode: 0x28));
    verify(
      () => store.setDisplayCode(
        address: 'AA:01',
        code: any(named: 'code'),
      ),
    ).called(2);
  });

  test('start is idempotent and stop ends the subscription', () async {
    sync
      ..start()
      ..start();
    await emit(const VehicleTelemetry(vehicleModelCode: 0x27));
    verify(() => store.setDisplayCode(address: 'AA:01', code: 0x27)).called(1);
    await sync.stop();
    await emit(const VehicleTelemetry(vehicleModelCode: 0x28));
    verifyNever(() => store.setDisplayCode(address: 'AA:01', code: 0x28));
  });
}
