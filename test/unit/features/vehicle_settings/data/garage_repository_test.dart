import 'dart:async';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/data/drift_garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/core/storage/database/app_database.dart';
import 'package:saddle/features/vehicle_settings/data/repositories/garage_repository_impl.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

class _Link extends Mock implements IVehicleLink {}

void main() {
  late AppDatabase db;
  late InMemoryPreferencesStore prefs;
  late DriftGarageStore store;
  late _Link link;
  late GarageRepositoryImpl repository;
  var clock = DateTime.utc(2025);

  setUp(() async {
    db = AppDatabase(executor: NativeDatabase.memory());
    prefs = InMemoryPreferencesStore();
    clock = DateTime.utc(2025);
    store = DriftGarageStore(
      database: db,
      prefs: prefs,
      clock: () => clock = clock.add(const Duration(minutes: 1)),
    );
    await store.load();
    await store.add(address: 'AA:01', name: 'Comet');
    await store.add(address: 'AA:02', name: 'Bolt');
    link = _Link();
    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.disconnected);
    when(() => link.disconnect()).thenAnswer((_) async {});
    when(() => link.reloadVehicle()).thenAnswer((_) async {});
    repository = GarageRepositoryImpl(store: store, link: link);
  });

  tearDown(() => db.close());

  test('watch starts with the current garage and follows changes', () async {
    final seen = <Garage>[];
    final subscription = repository.watch().listen(seen.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    await store.rename(address: 'AA:01', name: 'Zippy');
    await pumpEventQueue();
    expect(seen.map((garage) => garage.selectedAddress), ['AA:02', 'AA:02']);
    expect(seen.last.bikes.first.name, 'Zippy');
  });

  test('updateProfile saves the profile for the named bike', () async {
    const profile = VehicleProfile(registration: 'KA01', tankLitres: 5.8);
    final result = await repository.updateProfile(
      address: 'AA:01',
      profile: profile,
    );
    expect(result.isRight(), isTrue);
    expect(store.current.bikes.first.profile, profile);
    expect(store.current.bikes.last.profile, const VehicleProfile());
  });

  test('watch maps store errors to failures', () async {
    final failing = _FailingStore(store: store);
    final errors = <Object>[];
    final subscription = GarageRepositoryImpl(
      store: failing,
      link: link,
    ).watch().listen((_) {}, onError: errors.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();
    failing.fail();
    await pumpEventQueue();
    expect(errors.single, isA<Failure>());
  });

  group('select', () {
    test('switches the scooter and reloads an idle link', () async {
      final result = await repository.select(address: 'AA:01');
      expect(result.isRight(), isTrue);
      expect(store.current.selectedAddress, 'AA:01');
      verify(() => link.reloadVehicle()).called(1);
      verifyNever(() => link.disconnect());
    });

    test('drops a live link before switching', () async {
      when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
      await repository.select(address: 'AA:01');
      verifyInOrder([() => link.disconnect(), () => link.reloadVehicle()]);
    });

    test('selecting the current scooter does nothing', () async {
      await repository.select(address: 'AA:02');
      verifyNever(() => link.reloadVehicle());
      verifyNever(() => link.disconnect());
    });

    test('a storage error becomes a failure', () async {
      prefs.failWrites = true;
      final failure = (await repository.select(
        address: 'AA:01',
      )).getLeft().toNullable();
      expect(failure?.type, FailureType.storage);
    });
  });

  test('rename changes the name only', () async {
    final result = await repository.rename(address: 'AA:01', name: 'Zippy');
    expect(result.isRight(), isTrue);
    expect(store.current.bikes.first.name, 'Zippy');
    verifyNever(() => link.reloadVehicle());
  });

  group('remove', () {
    test('removing the selected scooter moves the link to the next', () async {
      when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
      final result = await repository.remove(address: 'AA:02');
      expect(result.isRight(), isTrue);
      expect(store.current.selectedAddress, 'AA:01');
      verifyInOrder([() => link.disconnect(), () => link.reloadVehicle()]);
    });

    test('removing another scooter leaves the link alone', () async {
      when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
      await repository.remove(address: 'AA:01');
      expect(store.current.bikes.single.address, 'AA:02');
      verifyNever(() => link.disconnect());
      verifyNever(() => link.reloadVehicle());
    });

    test('removing the last scooter clears the selection', () async {
      await repository.remove(address: 'AA:02');
      await repository.remove(address: 'AA:01');
      expect(store.current, const Garage());
    });
  });
}

class _FailingStore extends Fake implements DriftGarageStore {
  _FailingStore({required DriftGarageStore store}) : _store = store;

  final DriftGarageStore _store;
  final _errors = StreamController<Garage>.broadcast();

  void fail() => _errors.addError(StateError('db gone'));

  @override
  Garage get current => _store.current;

  @override
  Stream<Garage> get changes => _errors.stream;
}
