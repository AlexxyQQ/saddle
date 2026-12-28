import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/data/drift_garage_store.dart';
import 'package:saddle/core/services/vehicle/data/preferences_paired_vehicle_store.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/storage/database/app_database.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

void main() {
  late AppDatabase db;
  late InMemoryPreferencesStore prefs;
  late DateTime now;
  late DriftGarageStore store;

  setUp(() {
    db = AppDatabase(executor: NativeDatabase.memory());
    prefs = InMemoryPreferencesStore();
    now = DateTime.utc(2025);
    store = DriftGarageStore(database: db, prefs: prefs, clock: () => now);
  });

  tearDown(() => db.close());

  Future<void> tick() async => now = now.add(const Duration(minutes: 1));

  test('the table mirrors the Kotlin bikes table', () async {
    final columns = await db
        .customSelect("SELECT name FROM pragma_table_info('bikes')")
        .map((row) => row.read<String>('name'))
        .get();
    expect(
      columns,
      containsAll(<String>[
        'address',
        'name',
        'ble_name',
        'model',
        'added',
        'display_code',
        'registration',
        'purchase_date',
        'purchase_odometer_km',
        'tank_litres',
        'rated_kmpl',
        'learned_kmpl',
        'full_range_km',
        'last_service_date',
        'last_service_odometer_km',
        'service_interval_km',
        'service_interval_months',
        'insurance_expiry',
        'puc_expiry',
        'notes',
      ]),
    );
    final key = await db
        .customSelect(
          "SELECT name FROM pragma_table_info('bikes') WHERE pk = 1",
        )
        .map((row) => row.read<String>('name'))
        .getSingle();
    expect(key, 'address');
  });

  group('load', () {
    test('an empty install loads an empty garage', () async {
      await store.load();
      expect(store.current, const Garage());
    });

    test('adopts the legacy paired scooter and drops its prefs key', () async {
      await PreferencesPairedVehicleStore(prefs: prefs).save(
        vehicle: const PairedVehicle(
          address: 'AA:01',
          name: 'TVSBT01',
          model: VehicleModel.raider,
        ),
      );
      await store.load();
      expect(store.current.selectedAddress, 'AA:01');
      expect(store.current.selected?.name, 'TVSBT01');
      expect(store.current.selected?.bleName, 'TVSBT01');
      expect(store.current.selected?.model, VehicleModel.raider);
      expect(store.current.selected?.added.isAtSameMomentAs(now), isTrue);
      expect(
        prefs.getString(key: PreferencesPairedVehicleStore.pairedVehicleKey),
        isNull,
      );
      expect(prefs.getString(key: DriftGarageStore.selectedKey), 'AA:01');
    });

    test('a legacy record for a known scooter keeps the saved row', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.rename(address: 'AA:01', name: 'Kept');
      await prefs.setString(
        key: PreferencesPairedVehicleStore.pairedVehicleKey,
        value: '{"address":"AA:01","name":"TVSBT01"}',
      );
      await store.load();
      expect(store.current.bikes.single.name, 'Kept');
      expect(
        prefs.getString(key: PreferencesPairedVehicleStore.pairedVehicleKey),
        isNull,
      );
    });

    test('an unreadable legacy record is left alone', () async {
      await prefs.setString(
        key: PreferencesPairedVehicleStore.pairedVehicleKey,
        value: 'not json',
      );
      await store.load();
      expect(store.current.isEmpty, isTrue);
      expect(
        prefs.getString(key: PreferencesPairedVehicleStore.pairedVehicleKey),
        'not json',
      );
    });

    test('a saved selection survives a restart', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await tick();
      await store.add(address: 'AA:02', name: 'Bolt');
      await store.select(address: 'AA:01');
      final reloaded = DriftGarageStore(database: db, prefs: prefs);
      await reloaded.load();
      expect(reloaded.current.selectedAddress, 'AA:01');
      expect(reloaded.current.bikes.map((bike) => bike.address), [
        'AA:01',
        'AA:02',
      ]);
    });
  });

  group('add', () {
    test('adds scooters in pairing order and selects the new one', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await tick();
      await store.add(address: 'AA:02', name: 'Bolt');
      expect(store.current.bikes.map((bike) => bike.address), [
        'AA:01',
        'AA:02',
      ]);
      expect(store.current.selectedAddress, 'AA:02');
    });

    test('re-pairing a saved scooter keeps its model and place', () async {
      await store.save(
        vehicle: const PairedVehicle(
          address: 'AA:01',
          name: 'Comet',
          model: VehicleModel.ntorqSmartXonnect,
          detected: true,
        ),
      );
      await tick();
      await store.add(address: 'AA:02', name: 'Bolt');
      await tick();
      await store.add(address: 'AA:01', name: 'TVSBT01');
      final bike = store.current.selected!;
      expect(bike.address, 'AA:01');
      expect(bike.name, 'TVSBT01');
      expect(bike.model, VehicleModel.ntorqSmartXonnect);
      expect(bike.detected, isTrue);
      expect(store.current.bikes.first.address, 'AA:01');
    });

    test('emits every change', () async {
      final seen = <Garage>[];
      final subscription = store.changes.listen(seen.add);
      addTearDown(subscription.cancel);
      await store.add(address: 'AA:01', name: 'Comet');
      expect(seen.single.selectedAddress, 'AA:01');
    });
  });

  group('profile', () {
    final profile = VehicleProfile(
      registration: 'KA01AB1234',
      purchaseDate: DateTime(2024, 3, 9),
      purchaseOdometerKm: 12,
      tankLitres: 5.8,
      ratedKmpl: 42.5,
      learnedKmpl: 44.25,
      fuelAnchorOdometerTenths: 31234,
      fuelAnchorLitres: 3.75,
      fullRangeKm: 80,
      lastServiceDate: DateTime(2025, 6),
      lastServiceOdometerKm: 3100,
      serviceIntervalKm: 3000,
      serviceIntervalMonths: 6,
      insuranceExpiry: DateTime(2026, 3, 8),
      pucExpiry: DateTime(2025, 12, 30),
      notes: 'Chain lube monthly',
    );

    test('a new scooter starts with an empty profile', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      expect(store.current.selected?.profile, const VehicleProfile());
    });

    test('updateProfile round-trips every field', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.updateProfile(address: 'AA:01', profile: profile);
      expect(store.current.selected?.profile, profile);
      final reloaded = DriftGarageStore(database: db, prefs: prefs);
      await reloaded.load();
      expect(reloaded.current.selected?.profile, profile);
    });

    test('updateProfile clears fields set to null and trims text', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.updateProfile(address: 'AA:01', profile: profile);
      await store.updateProfile(
        address: 'AA:01',
        profile: const VehicleProfile(registration: '  ', notes: ' hi '),
      );
      expect(
        store.current.selected?.profile,
        const VehicleProfile(notes: 'hi'),
      );
    });

    test('updateProfile only touches the named scooter', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await tick();
      await store.add(address: 'AA:02', name: 'Bolt');
      await store.updateProfile(address: 'AA:01', profile: profile);
      expect(store.current.bikes.last.profile, const VehicleProfile());
      expect(store.current.bikes.first.profile, profile);
    });

    test('updateProfile emits the new garage', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      final seen = <Garage>[];
      final subscription = store.changes.listen(seen.add);
      addTearDown(subscription.cancel);
      await store.updateProfile(address: 'AA:01', profile: profile);
      expect(seen.single.selected?.profile, profile);
    });

    test('setLearnedKmpl writes and clears only the learned mileage', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.updateProfile(address: 'AA:01', profile: profile);
      await store.setLearnedKmpl(address: 'AA:01', kmpl: 51);
      expect(store.current.selected?.profile.learnedKmpl, 51);
      expect(store.current.selected?.profile.ratedKmpl, 42.5);
      await store.setLearnedKmpl(address: 'AA:01', kmpl: null);
      expect(store.current.selected?.profile.learnedKmpl, isNull);
      expect(store.current.selected?.profile.tankLitres, 5.8);
    });

    test('setFuelAnchor writes and clears only the anchor', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.updateProfile(address: 'AA:01', profile: profile);
      await store.setFuelAnchor(
        address: 'AA:01',
        odometerTenths: 40000,
        litres: 2.5,
      );
      expect(
        store.current.selected?.profile,
        profile.copyWith(
          fuelAnchorOdometerTenths: 40000,
          fuelAnchorLitres: 2.5,
        ),
      );
      final reloaded = DriftGarageStore(database: db, prefs: prefs);
      await reloaded.load();
      expect(reloaded.current.selected?.profile.fuelAnchor?.litres, 2.5);
      await store.setFuelAnchor(
        address: 'AA:01',
        odometerTenths: null,
        litres: null,
      );
      expect(store.current.selected?.profile.fuelAnchor, isNull);
      expect(store.current.selected?.profile.learnedKmpl, 44.25);
    });

    test('re-saving or renaming keeps the profile', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.updateProfile(address: 'AA:01', profile: profile);
      await store.save(
        vehicle: const PairedVehicle(
          address: 'AA:01',
          name: 'Comet',
          model: VehicleModel.ntorqU716,
        ),
      );
      await store.rename(address: 'AA:01', name: 'Zip');
      await store.add(address: 'AA:01', name: 'TVSBT01');
      expect(store.current.selected?.profile, profile);
    });
  });

  group('save', () {
    test('updates the model without moving the selection', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await tick();
      await store.add(address: 'AA:02', name: 'Bolt');
      await store.save(
        vehicle: const PairedVehicle(
          address: 'AA:01',
          name: 'Comet',
          model: VehicleModel.raider,
        ),
      );
      expect(store.current.selectedAddress, 'AA:02');
      expect(store.current.bikes.first.model, VehicleModel.raider);
      expect(store.current.bikes.first.paired.picked, VehicleModel.raider);
    });

    test('the first scooter saved becomes the selected one', () async {
      await store.save(
        vehicle: const PairedVehicle(address: 'AA:01', name: 'Comet'),
      );
      expect(store.current.selectedAddress, 'AA:01');
    });

    test('keeps the display code and the added time', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.setDisplayCode(address: 'AA:01', code: 0x27);
      await tick();
      await store.save(
        vehicle: const PairedVehicle(address: 'AA:01', name: 'Comet'),
      );
      expect(store.current.selected?.displayCode, 0x27);
      expect(
        store.current.selected?.added.isAtSameMomentAs(DateTime.utc(2025)),
        isTrue,
      );
    });

    test('an unknown model name reads as Auto', () async {
      await db
          .into(db.bikesTable)
          .insert(
            BikesTableCompanion.insert(
              address: 'AA:01',
              added: 1,
              model: const Value('gone'),
              detected: const Value(true),
            ),
          );
      await store.load();
      final bike = store.current.selected!;
      expect(bike.model, isNull);
      expect(bike.detected, isFalse);
      expect(bike.name, 'AA:01');
    });
  });

  group('rename', () {
    test('trims the new name', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.rename(address: 'AA:01', name: '  Zippy ');
      expect(store.current.selected?.name, 'Zippy');
    });

    test('keeps the Bluetooth name from pairing', () async {
      await store.add(address: 'AA:01', name: 'TVSRDB1');
      await store.rename(address: 'AA:01', name: 'Comet');
      final bike = store.current.selected!;
      expect(bike.name, 'Comet');
      expect(bike.bleName, 'TVSRDB1');
      expect(bike.paired.advertisedName, 'TVSRDB1');
    });

    test('saving the renamed scooter keeps its Bluetooth name', () async {
      await store.add(address: 'AA:01', name: 'TVSRDB1');
      await store.rename(address: 'AA:01', name: 'Comet');
      await store.save(
        vehicle: const PairedVehicle(
          address: 'AA:01',
          name: 'Comet',
          model: VehicleModel.raider,
        ),
      );
      expect(store.current.selected?.bleName, 'TVSRDB1');
    });

    test('a blank name falls back to the address', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.rename(address: 'AA:01', name: '  ');
      expect(store.current.selected?.name, 'AA:01');
    });
  });

  group('remove', () {
    test('removing the selected scooter selects the next saved one', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await tick();
      await store.add(address: 'AA:02', name: 'Bolt');
      await tick();
      await store.add(address: 'AA:03', name: 'Dash');
      await store.remove(address: 'AA:03');
      expect(store.current.selectedAddress, 'AA:01');
      expect(prefs.getString(key: DriftGarageStore.selectedKey), 'AA:01');
    });

    test('removing another scooter keeps the selection', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await tick();
      await store.add(address: 'AA:02', name: 'Bolt');
      await store.remove(address: 'AA:01');
      expect(store.current.selectedAddress, 'AA:02');
      expect(store.current.bikes, hasLength(1));
    });

    test(
      'removing a scooter preserves its historical rides and care rows',
      () async {
        await store.add(address: 'AA:01', name: 'Comet');
        await db.customStatement(
          "INSERT INTO rides (id, start, end_t, bike) VALUES (1, 1, 2, 'AA:01')",
        );
        await db.customStatement(
          "INSERT INTO items (bike, item) VALUES ('AA:01', 'oil')",
        );
        await store.remove(address: 'AA:01');

        expect(store.current.bikes, isEmpty);
        final rideCount = await db
            .customSelect('SELECT COUNT(*) AS c FROM rides')
            .map((row) => row.read<int>('c'))
            .getSingle();
        final itemCount = await db
            .customSelect('SELECT COUNT(*) AS c FROM items')
            .map((row) => row.read<int>('c'))
            .getSingle();
        expect(rideCount, 1);
        expect(itemCount, 1);
      },
    );

    test('removing the last scooter clears the selection', () async {
      await store.add(address: 'AA:01', name: 'Comet');
      await store.remove(address: 'AA:01');
      expect(store.current, const Garage());
      expect(prefs.getString(key: DriftGarageStore.selectedKey), isNull);
    });
  });

  test('concurrent writes are applied in order and keep the code', () async {
    await store.add(address: 'AA:01', name: 'Comet');
    await Future.wait([
      store.setDisplayCode(address: 'AA:01', code: 0x27),
      store.save(
        vehicle: const PairedVehicle(address: 'AA:01', name: 'Comet 2'),
      ),
      store.rename(address: 'AA:01', name: 'Comet 3'),
    ]);
    final bike = store.current.bikes.single;
    expect(bike.displayCode, 0x27);
    expect(bike.name, 'Comet 3');
  });

  test('selecting an unknown scooter falls back to the first', () async {
    await store.add(address: 'AA:01', name: 'Comet');
    await store.select(address: 'ZZ:99');
    expect(store.current.selectedAddress, 'AA:01');
  });

  test('a failed write surfaces as a storage exception', () async {
    await store.add(address: 'AA:01', name: 'Comet');
    prefs.failWrites = true;
    await expectLater(
      store.select(address: 'AA:01'),
      throwsA(isA<StorageException>()),
    );
  });

  test('a database error surfaces as a storage exception', () async {
    await db.customStatement('DROP TABLE bikes');
    await expectLater(
      store.add(address: 'AA:01', name: 'Comet'),
      throwsA(isA<StorageException>()),
    );
  });
}
