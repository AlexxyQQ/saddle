import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/data/drift_garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart'
    as cluster;
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/onboarding/data/data_sources/remote/vehicle_remote_data_source.dart';
import 'package:saddle/features/onboarding/data/models/vehicle_model.dart';
import 'package:saddle/features/onboarding/data/repositories/vehicle_pairing_repository_impl.dart';
import 'package:saddle/features/onboarding/domain/entities/vehicle.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

class FakeVehicleRemote implements IVehicleRemoteDataSource {
  VehicleModel found = const VehicleModel(
    id: 'C0:FF:EE:00:00:01',
    name: 'TVSBT01',
    rssi: -61,
  );
  AppException? scanError;
  AppException? connectError;
  final connected = <String>[];
  var disconnects = 0;

  @override
  Future<VehicleModel> scan() async {
    final error = scanError;
    if (error != null) {
      throw error;
    }
    return found;
  }

  @override
  Future<void> connect({required String vehicleId}) async {
    final error = connectError;
    if (error != null) {
      throw error;
    }
    connected.add(vehicleId);
  }

  @override
  Future<void> disconnect() async => disconnects++;
}

class _Link extends Mock implements IVehicleLink {}

void main() {
  late FakeVehicleRemote remote;
  late InMemoryPreferencesStore prefs;
  late AppDatabase db;
  late DriftGarageStore garage;
  late _Link link;
  late VehiclePairingRepositoryImpl repository;
  const vehicle = Vehicle(id: 'C0:FF:EE:00:00:01', name: 'TVSBT01', rssi: -61);

  setUp(() async {
    remote = FakeVehicleRemote();
    prefs = InMemoryPreferencesStore();
    db = AppDatabase(executor: NativeDatabase.memory());
    garage = DriftGarageStore(database: db, prefs: prefs);
    await garage.load();
    link = _Link();
    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.disconnected);
    when(() => link.disconnect()).thenAnswer((_) async {});
    when(() => link.reloadVehicle()).thenAnswer((_) async {});
    repository = VehiclePairingRepositoryImpl(
      remote: remote,
      garage: garage,
      link: link,
    );
  });

  tearDown(() => db.close());

  PairedVehicle? saved() => garage.current.selected?.paired;

  test('scan returns the nearest cluster as an entity', () async {
    final result = await repository.scan();
    expect(result.getRight().toNullable(), vehicle);
    verifyNever(() => link.disconnect());
  });

  test('scan frees a live link so a new scooter can be found', () async {
    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
    await repository.scan();
    verify(() => link.disconnect()).called(1);
  });

  test('a scan that finds nothing becomes a Bluetooth failure', () async {
    remote.scanError = const BluetoothException(
      reason: BluetoothFailureReason.deviceNotFound,
    );
    final failure = (await repository.scan()).getLeft().toNullable()!;
    expect(failure.type, FailureType.bluetooth);
    expect(
      failure.messageKey,
      BluetoothFailureReason.deviceNotFound.messageKey,
    );
  });

  test('connecting links the vehicle and saves it as the paired one', () async {
    final result = await repository.connect(vehicle: vehicle);
    expect(result.isRight(), isTrue);
    expect(remote.connected, [vehicle.id]);
    expect(
      saved(),
      PairedVehicle(
        address: vehicle.id,
        name: vehicle.name,
        bleName: vehicle.name,
      ),
    );
    verify(() => link.reloadVehicle()).called(1);
  });

  test('pairing another scooter adds it to the garage', () async {
    await garage.add(address: 'AA:01', name: 'Comet');
    await repository.connect(vehicle: vehicle);
    expect(garage.current.bikes.map((bike) => bike.address), [
      'AA:01',
      vehicle.id,
    ]);
    expect(garage.current.selectedAddress, vehicle.id);
  });

  test('re-pairing a saved scooter keeps its model', () async {
    await garage.save(
      vehicle: PairedVehicle(
        address: vehicle.id,
        name: 'Comet',
        model: cluster.VehicleModel.raider,
      ),
    );
    await repository.connect(vehicle: vehicle);
    expect(garage.current.bikes, hasLength(1));
    expect(saved()?.model, cluster.VehicleModel.raider);
    expect(saved()?.name, vehicle.name);
  });

  test('a failed connection saves nothing', () async {
    remote.connectError = const BluetoothException(
      reason: BluetoothFailureReason.incompatible,
    );
    final failure = (await repository.connect(
      vehicle: vehicle,
    )).getLeft().toNullable()!;
    expect(failure.messageKey, BluetoothFailureReason.incompatible.messageKey);
    expect(saved(), isNull);
  });

  test('a failed save is reported even though the link is up', () async {
    prefs.failWrites = true;
    final failure = (await repository.connect(
      vehicle: vehicle,
    )).getLeft().toNullable()!;
    expect(failure.type, FailureType.storage);
  });

  test('pairing releases its check connection for the vehicle link', () async {
    await repository.connect(
      vehicle: const Vehicle(
        id: 'C0:FF:EE:00:00:01',
        name: 'TVSBT01',
        rssi: -61,
      ),
    );
    expect(remote.disconnects, 1);
  });

  test('disconnect drops the link', () async {
    expect((await repository.disconnect()).isRight(), isTrue);
    expect(remote.disconnects, 1);
  });
}
