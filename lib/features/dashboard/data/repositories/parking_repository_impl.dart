import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/entities/parked_spot.dart';
import '../../domain/repositories/parking_repository.dart';
import '../data_sources/local/dashboard_local_data_source.dart';
import '../data_sources/remote/parking_location_data_source.dart';
import '../models/parked_spot_model.dart';

@LazySingleton(as: IParkingRepository)
class ParkingRepositoryImpl implements IParkingRepository {
  const ParkingRepositoryImpl({
    required IDashboardLocalDataSource local,
    required IParkingLocationDataSource location,
    @ignoreParam DateTime Function() now = DateTime.now,
  }) : _local = local,
       _location = location,
       _now = now;
  final IDashboardLocalDataSource _local;
  final IParkingLocationDataSource _location;
  final DateTime Function() _now;

  @override
  ResultFuture<ParkedSpot?> lastParked() =>
      guard(() async => _local.readParked()?.toEntity());

  @override
  ResultFuture<ParkedSpot> recordParking() => guard(() async {
    final parkedAt = _now();
    final position = await _location.currentPosition();
    final label = await guard(
      () => _location.place(
        latitude: position.latitude,
        longitude: position.longitude,
      ),
    );
    final spot = ParkedSpotModel(
      latitude: position.latitude,
      longitude: position.longitude,
      parkedAt: parkedAt,
      place: label.toNullable(),
    );
    await _local.saveParked(model: spot);
    return spot.toEntity();
  });
}
