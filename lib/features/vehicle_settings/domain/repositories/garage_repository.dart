import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/entities/garage.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';

abstract interface class IGarageRepository {
  Stream<Garage> watch();

  ResultFuture<void> select({required String address});

  ResultFuture<void> rename({required String address, required String name});

  ResultFuture<void> remove({required String address});

  ResultFuture<void> updateProfile({
    required String address,
    required VehicleProfile profile,
  });
}
