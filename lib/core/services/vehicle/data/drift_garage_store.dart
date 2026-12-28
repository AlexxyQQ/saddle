import 'dart:async';

import 'package:drift/drift.dart';
import 'package:injectable/injectable.dart';

import '../../../error/app_exception.dart';
import '../../../generic/data/async_lock.dart';
import '../../../storage/database/app_database.dart';
import '../../../storage/key_value_stores.dart';
import '../domain/entities/garage.dart';
import '../domain/entities/paired_vehicle.dart';
import '../domain/entities/vehicle_profile.dart';
import '../domain/garage_store.dart';
import 'helpers/bike_rows.dart';
import 'preferences_paired_vehicle_store.dart';

@LazySingleton(as: IGarageStore)
class DriftGarageStore implements IGarageStore {
  DriftGarageStore({
    required AppDatabase database,
    required IPreferencesStore prefs,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _db = database,
       _prefs = prefs,
       _clock = clock;

  static const String selectedKey = 'garage.selected';

  final AppDatabase _db;
  final IPreferencesStore _prefs;
  final DateTime Function() _clock;
  final AsyncLock _lock = AsyncLock();
  final _changes = StreamController<Garage>.broadcast(sync: true);
  Garage _garage = const Garage();

  @override
  Garage get current => _garage;

  @override
  Stream<Garage> get changes => _changes.stream;

  @override
  Future<void> load() => _guard(() async {
    final adopted = _readLegacy(
      legacy: PreferencesPairedVehicleStore(prefs: _prefs),
    );
    if (adopted != null) {
      if (await _find(address: adopted.address) == null) {
        await _upsert(vehicle: adopted);
      }
      if (_prefs.getString(key: selectedKey) == null) {
        await _prefs.setString(key: selectedKey, value: adopted.address);
      }
      await _prefs.remove(key: PreferencesPairedVehicleStore.pairedVehicleKey);
    }
    await _reload();
  });

  @override
  Future<void> add({required String address, required String name}) =>
      _guard(() async {
        final existing = _paired(row: await _find(address: address));
        await _upsert(
          vehicle:
              existing?.copyWith(name: name, bleName: name) ??
              PairedVehicle(address: address, name: name, bleName: name),
        );
        await _prefs.setString(key: selectedKey, value: address);
        await _reload();
      });

  @override
  Future<void> save({required PairedVehicle vehicle}) => _guard(() async {
    await _upsert(vehicle: vehicle);
    await _reload();
  });

  @override
  Future<void> select({required String address}) => _guard(() async {
    await _prefs.setString(key: selectedKey, value: address);
    await _reload();
  });

  @override
  Future<void> rename({required String address, required String name}) =>
      _guard(() async {
        final trimmed = name.trim();
        await (_db.update(
          _db.bikesTable,
        )..where((row) => row.address.equals(address))).write(
          BikesTableCompanion(name: Value(trimmed.isEmpty ? null : trimmed)),
        );
        await _reload();
      });

  @override
  Future<void> remove({required String address}) => _guard(() async {
    await (_db.delete(
      _db.bikesTable,
    )..where((row) => row.address.equals(address))).go();
    if (_prefs.getString(key: selectedKey) == address) {
      await _prefs.remove(key: selectedKey);
    }
    await _reload();
  });

  @override
  Future<void> setDisplayCode({required String address, required int code}) =>
      _guard(() async {
        await (_db.update(_db.bikesTable)
              ..where((row) => row.address.equals(address)))
            .write(BikesTableCompanion(displayCode: Value(code)));
        await _reload();
      });

  @override
  Future<void> updateProfile({
    required String address,
    required VehicleProfile profile,
  }) => _guard(() async {
    await (_db.update(_db.bikesTable)
          ..where((row) => row.address.equals(address)))
        .write(BikeRows.companion(profile: profile));
    await _reload();
  });

  @override
  Future<void> setLearnedKmpl({
    required String address,
    required double? kmpl,
  }) => _guard(() async {
    await (_db.update(_db.bikesTable)
          ..where((row) => row.address.equals(address)))
        .write(BikesTableCompanion(learnedKmpl: Value(kmpl)));
    await _reload();
  });

  @override
  Future<void> setFuelAnchor({
    required String address,
    required int? odometerTenths,
    required double? litres,
  }) => _guard(() async {
    await (_db.update(
      _db.bikesTable,
    )..where((row) => row.address.equals(address))).write(
      BikesTableCompanion(
        fuelAnchorOdometerTenths: Value(odometerTenths),
        fuelAnchorLitres: Value(litres),
      ),
    );
    await _reload();
  });

  PairedVehicle? _readLegacy({required PreferencesPairedVehicleStore legacy}) {
    try {
      return legacy.read();
    } on StorageException {
      return null;
    }
  }

  PairedVehicle? _paired({required BikeRow? row}) =>
      row == null ? null : BikeRows.bike(row: row).paired;

  Future<BikeRow?> _find({required String address}) => (_db.select(
    _db.bikesTable,
  )..where((row) => row.address.equals(address))).getSingleOrNull();

  Future<void> _upsert({required PairedVehicle vehicle}) async {
    final existing = await _find(address: vehicle.address);
    final model = vehicle.model;
    await _db
        .into(_db.bikesTable)
        .insertOnConflictUpdate(
          BikesTableCompanion.insert(
            address: vehicle.address,
            name: Value(vehicle.name),
            model: Value(model?.name),
            bleName: Value(
              vehicle.bleName ??
                  (existing == null ? vehicle.name : existing.bleName),
            ),
            detected: Value(model != null && vehicle.detected),
            added: existing?.added ?? _clock().millisecondsSinceEpoch ~/ 1000,
          ),
        );
  }

  Future<void> _reload() async {
    final rows =
        await (_db.select(_db.bikesTable)..orderBy([
              (row) => OrderingTerm.asc(row.added),
              (row) => OrderingTerm.asc(row.rowId),
            ]))
            .get();
    final bikes = [for (final row in rows) BikeRows.bike(row: row)];
    final saved = _prefs.getString(key: selectedKey);
    final selected = bikes.any((bike) => bike.address == saved)
        ? saved
        : bikes.firstOrNull?.address;
    if (selected != saved && selected != null) {
      await _prefs.setString(key: selectedKey, value: selected);
    }
    _garage = Garage(bikes: bikes, selectedAddress: selected);
    _changes.add(_garage);
  }

  Future<void> _guard(Future<void> Function() body) async {
    try {
      await _lock.synchronized(body);
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw StorageException(cause: error);
    }
  }
}
