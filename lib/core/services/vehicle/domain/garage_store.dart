import 'entities/garage.dart';
import 'entities/paired_vehicle.dart';
import 'entities/vehicle_profile.dart';

abstract interface class IGarageStore {
  Garage get current;

  Stream<Garage> get changes;

  Future<void> load();

  Future<void> add({required String address, required String name});

  Future<void> save({required PairedVehicle vehicle});

  Future<void> select({required String address});

  Future<void> rename({required String address, required String name});

  Future<void> remove({required String address});

  Future<void> setDisplayCode({required String address, required int code});

  Future<void> updateProfile({
    required String address,
    required VehicleProfile profile,
  });

  Future<void> setLearnedKmpl({required String address, required double? kmpl});

  Future<void> setFuelAnchor({
    required String address,
    required int? odometerTenths,
    required double? litres,
  });
}
