import '../../../../core/error/typedef.dart';
import '../entities/vehicle.dart';

abstract interface class IVehiclePairingRepository {
  ResultFuture<Vehicle> scan();

  ResultFuture<void> connect({required Vehicle vehicle});

  ResultFuture<void> disconnect();
}
