import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/garage_store.dart';
import 'package:saddle/core/services/vehicle/domain/paired_vehicle_store.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/dashboard/data/data_sources/local/preferences_dashboard_data_source.dart';
import 'package:saddle/features/dashboard/data/repositories/vehicle_session_repository_impl.dart';
import 'package:saddle/features/dashboard/domain/entities/telemetry_snapshot.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

class _Link extends Mock implements IVehicleLink {}

class _Store extends Mock implements IPairedVehicleStore {}

class _Garage extends Fake implements IGarageStore {
  _Garage({required this.current});

  final _changes = StreamController<Garage>.broadcast(sync: true);

  @override
  Garage current;

  @override
  Stream<Garage> get changes => _changes.stream;

  void update(Garage garage) {
    current = garage;
    _changes.add(garage);
  }
}

class _CountingPrefs extends InMemoryPreferencesStore {
  int writes = 0;

  @override
  Future<void> setString({required String key, required String value}) async {
    await super.setString(key: key, value: value);
    writes++;
  }
}

void main() {
  const prefix = PreferencesDashboardDataSource.telemetryPrefix;
  const bikeA = PairedVehicle(address: 'A', name: 'Comet');
  const bikeB = PairedVehicle(address: 'B', name: 'Raider');
  final start = DateTime(2026, 12, 4, 9);
  late _Link link;
  late _Store store;
  late _Garage garage;
  late _CountingPrefs prefs;
  late StreamController<VehicleTelemetry> events;
  late DateTime now;

  GarageBike bike(String address) =>
      GarageBike(address: address, name: address, added: start);

  setUp(() {
    events = StreamController<VehicleTelemetry>.broadcast(sync: true);
    link = _Link();
    store = _Store();
    garage = _Garage(
      current: Garage(bikes: [bike('A'), bike('B')], selectedAddress: 'A'),
    );
    prefs = _CountingPrefs();
    now = start;
    when(() => link.telemetry).thenAnswer((_) => events.stream);
    when(store.read).thenReturn(bikeA);
  });

  tearDown(() => events.close());

  VehicleSessionRepositoryImpl build() => VehicleSessionRepositoryImpl(
    link: link,
    pairedStore: store,
    garage: garage,
    local: PreferencesDashboardDataSource(prefs: prefs),
    clock: () => now,
  );

  Map<String, dynamic>? stored(String address) {
    final value = prefs.getString(key: '$prefix$address');
    return value == null ? null : jsonDecode(value) as Map<String, dynamic>;
  }

  T? result<T>(FakeAsync async, Future<T> future) {
    T? value;
    unawaited(future.then((resolved) => value = resolved));
    async.flushMicrotasks();
    return value;
  }

  void elapse(FakeAsync async, Duration step) {
    now = now.add(step);
    async.elapse(step);
  }

  group('watchProfile', () {
    test('starts with the selected bike profile and follows edits', () async {
      const profile = VehicleProfile(tankLitres: 5.8);
      garage.update(
        Garage(
          bikes: [
            bike('A').copyWith(profile: profile),
            bike('B'),
          ],
          selectedAddress: 'A',
        ),
      );
      final seen = <VehicleProfile>[];
      final subscription = build().watchProfile().listen(seen.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      garage.update(
        Garage(
          bikes: [
            bike('A').copyWith(profile: profile.copyWith(ratedKmpl: 40)),
            bike('B'),
          ],
          selectedAddress: 'A',
        ),
      );
      await pumpEventQueue();
      expect(seen, [profile, profile.copyWith(ratedKmpl: 40)]);
    });

    test('is distinct and follows the selection', () async {
      garage.update(
        Garage(
          bikes: [
            bike('A').copyWith(profile: const VehicleProfile(tankLitres: 5)),
            bike('B').copyWith(profile: const VehicleProfile(tankLitres: 9)),
          ],
          selectedAddress: 'A',
        ),
      );
      final seen = <VehicleProfile>[];
      final subscription = build().watchProfile().listen(seen.add);
      addTearDown(subscription.cancel);
      garage
        ..update(garage.current.copyWith(selectedAddress: 'A'))
        ..update(garage.current.copyWith(selectedAddress: 'B'));
      await pumpEventQueue();
      expect(seen, [
        const VehicleProfile(tankLitres: 5),
        const VehicleProfile(tankLitres: 9),
      ]);
    });

    test('an empty garage gives an empty profile', () async {
      garage.update(const Garage());
      expect(await build().watchProfile().first, const VehicleProfile());
    });
  });

  test('stores the snapshot under the bike address with a timestamp', () {
    fakeAsync((async) {
      final repo = build();
      events.add(const VehicleTelemetry(odometerTenths: 400, speedKmh: 8));
      async.flushMicrotasks();
      expect(stored('A'), {
        'odometer_tenths': 400,
        'fuel_step': null,
        'average_economy_kmpl': null,
        'range_km': null,
        'saved_at': start.millisecondsSinceEpoch,
      });
      expect(
        result(async, repo.lastTelemetry())?.toNullable(),
        TelemetrySnapshot(
          telemetry: const VehicleTelemetry(odometerTenths: 400),
          savedAt: start,
        ),
      );
    });
  });

  test('ignores frames without durable readings', () {
    fakeAsync((async) {
      final repo = build();
      events.add(const VehicleTelemetry(speedKmh: 8));
      async.flushMicrotasks();
      expect(prefs.writes, 0);
      expect(result(async, repo.lastTelemetry())?.toNullable(), isNull);
    });
  });

  test('writes at most once every 5 s and keeps the latest values', () {
    fakeAsync((async) {
      final repo = build();
      events.add(const VehicleTelemetry(odometerTenths: 400));
      async.flushMicrotasks();
      elapse(async, const Duration(seconds: 1));
      events.add(const VehicleTelemetry(odometerTenths: 401, fuelStep: 3));
      elapse(async, const Duration(seconds: 1));
      events.add(const VehicleTelemetry(odometerTenths: 402, fuelStep: 3));
      async.flushMicrotasks();
      expect(prefs.writes, 1);
      expect(
        result(async, repo.lastTelemetry())?.toNullable(),
        TelemetrySnapshot(
          telemetry: const VehicleTelemetry(odometerTenths: 402, fuelStep: 3),
          savedAt: start.add(const Duration(seconds: 2)),
        ),
      );
      elapse(async, const Duration(seconds: 3));
      expect(prefs.writes, 2);
      expect(stored('A')?['odometer_tenths'], 402);
      expect(
        stored('A')?['saved_at'],
        start.add(const Duration(seconds: 2)).millisecondsSinceEpoch,
      );
    });
  });

  test('another bike never sees the previous bike snapshot', () {
    fakeAsync((async) {
      final repo = build();
      events.add(const VehicleTelemetry(odometerTenths: 400, fuelStep: 5));
      async.flushMicrotasks();
      when(store.read).thenReturn(bikeB);
      expect(result(async, repo.lastTelemetry())?.toNullable(), isNull);
      elapse(async, const Duration(seconds: 1));
      events.add(const VehicleTelemetry(odometerTenths: 90));
      async.flushMicrotasks();
      expect(
        result(async, repo.lastTelemetry())?.toNullable()?.telemetry,
        const VehicleTelemetry(odometerTenths: 90),
      );
      expect(stored('A')?['fuel_step'], 5);
      expect(stored('B')?['fuel_step'], isNull);
    });
  });

  test('removing a bike clears its snapshot', () {
    fakeAsync((async) {
      final repo = build();
      events.add(const VehicleTelemetry(odometerTenths: 400));
      async.flushMicrotasks();
      garage.update(Garage(bikes: [bike('B')], selectedAddress: 'B'));
      async.flushMicrotasks();
      expect(stored('A'), isNull);
      when(store.read).thenReturn(bikeA);
      expect(result(async, repo.lastTelemetry())?.toNullable(), isNull);
    });
  });

  test('dispose writes the pending snapshot', () async {
    final repo = build();
    events.add(const VehicleTelemetry(odometerTenths: 400));
    await Future<void>.delayed(Duration.zero);
    now = now.add(const Duration(seconds: 1));
    events.add(const VehicleTelemetry(odometerTenths: 410));
    await Future<void>.delayed(Duration.zero);
    expect(prefs.writes, 1);
    await repo.dispose();
    expect(prefs.writes, 2);
    expect(stored('A')?['odometer_tenths'], 410);
  });

  test('missing pairing returns deviceNotFound', () async {
    final repo = build();
    addTearDown(repo.dispose);
    when(store.read).thenReturn(null);
    expect(
      (await repo.connect()).getLeft().toNullable()?.messageKey,
      BluetoothFailureReason.deviceNotFound.messageKey,
    );
  });

  test('passes link streams and paired vehicle operations through', () async {
    final repo = build();
    addTearDown(repo.dispose);
    const status = Stream<VehicleLinkStatus>.empty();
    when(() => link.status).thenAnswer((_) => status);
    when(() => link.connect(vehicle: bikeA)).thenAnswer((_) async {});
    when(link.disconnect).thenAnswer((_) async {});
    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
    expect(await repo.watchStatus().toList(), [VehicleLinkStatus.connected]);
    expect(repo.watchTelemetry(), events.stream);
    expect((await repo.pairedVehicle()).toNullable(), bikeA);
    expect((await repo.connect()).isRight(), isTrue);
    expect((await repo.disconnect()).isRight(), isTrue);
    verify(() => link.connect(vehicle: bikeA)).called(1);
    verify(link.disconnect).called(1);
  });
}
