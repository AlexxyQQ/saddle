import 'entities/paired_vehicle.dart';

abstract interface class IPairedVehicleStore {
  PairedVehicle? read();

  Future<void> save({required PairedVehicle vehicle});
}
