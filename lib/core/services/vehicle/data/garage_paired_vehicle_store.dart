import 'package:injectable/injectable.dart';

import '../domain/entities/paired_vehicle.dart';
import '../domain/garage_store.dart';
import '../domain/paired_vehicle_store.dart';

@LazySingleton(as: IPairedVehicleStore)
class GaragePairedVehicleStore implements IPairedVehicleStore {
  const GaragePairedVehicleStore({required IGarageStore garage})
    : _garage = garage;

  final IGarageStore _garage;

  @override
  PairedVehicle? read() => _garage.current.selected?.paired;

  @override
  Future<void> save({required PairedVehicle vehicle}) =>
      _garage.save(vehicle: vehicle);
}
