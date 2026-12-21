import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/vehicle.dart';
import '../../domain/repositories/vehicle_pairing_repository.dart';
import '../data_sources/remote/vehicle_remote_data_source.dart';

@LazySingleton(as: IVehiclePairingRepository)
class VehiclePairingRepositoryImpl implements IVehiclePairingRepository {
  VehiclePairingRepositoryImpl({
    required IVehicleRemoteDataSource remote,
    required IGarageStore garage,
    required IVehicleLink link,
  }) : _remote = remote,
       _garage = garage,
       _link = link;

  final IVehicleRemoteDataSource _remote;
  final IGarageStore _garage;
  final IVehicleLink _link;

  @override
  ResultFuture<Vehicle> scan() => guard(() async {
    if (_link.currentStatus != VehicleLinkStatus.disconnected) {
      await _link.disconnect();
    }
    return (await _remote.scan()).toEntity();
  });

  @override
  ResultFuture<void> connect({required Vehicle vehicle}) => guard(() async {
    await _remote.connect(vehicleId: vehicle.id);
    await _remote.disconnect();
    await _garage.add(address: vehicle.id, name: vehicle.name);
    await _link.reloadVehicle();
  });

  @override
  ResultFuture<void> disconnect() => guard(_remote.disconnect);
}
