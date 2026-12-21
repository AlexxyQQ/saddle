import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/guard_stream.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/entities/garage.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/repositories/garage_repository.dart';

@LazySingleton(as: IGarageRepository)
class GarageRepositoryImpl implements IGarageRepository {
  const GarageRepositoryImpl({
    required IGarageStore store,
    required IVehicleLink link,
  }) : _store = store,
       _link = link;

  final IGarageStore _store;
  final IVehicleLink _link;

  @override
  Stream<Garage> watch() => guardStream(
    Rx.defer(() => _store.changes.startWith(_store.current)).distinct(),
  );

  @override
  ResultFuture<void> select({required String address}) => guard(() async {
    if (_store.current.selectedAddress == address) {
      return;
    }
    await _releaseLink();
    await _store.select(address: address);
    await _link.reloadVehicle();
  });

  @override
  ResultFuture<void> rename({required String address, required String name}) =>
      guard(() => _store.rename(address: address, name: name));

  @override
  ResultFuture<void> remove({required String address}) => guard(() async {
    final selected = _store.current.selectedAddress == address;
    if (selected) {
      await _releaseLink();
    }
    await _store.remove(address: address);
    if (selected) {
      await _link.reloadVehicle();
    }
  });

  @override
  ResultFuture<void> updateProfile({
    required String address,
    required VehicleProfile profile,
  }) => guard(() => _store.updateProfile(address: address, profile: profile));

  Future<void> _releaseLink() async {
    if (_link.currentStatus != VehicleLinkStatus.disconnected) {
      await _link.disconnect();
    }
  }
}
