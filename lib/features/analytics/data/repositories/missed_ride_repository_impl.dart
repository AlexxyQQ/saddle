import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/guard_stream.dart';
import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../domain/entities/missed_ride.dart';
import '../../domain/repositories/missed_ride_repository.dart';
import '../data_sources/local/missed_ride_local_data_source.dart';

@LazySingleton(as: IMissedRideRepository)
class MissedRideRepositoryImpl implements IMissedRideRepository {
  MissedRideRepositoryImpl({
    required IMissedRideLocalDataSource local,
    required IGarageStore garage,
  }) : _local = local,
       _garage = garage;

  final IMissedRideLocalDataSource _local;
  final IGarageStore _garage;

  @override
  Stream<List<MissedRide>> watch() => guardStream(
    _garage.changes
        .startWith(_garage.current)
        .map((garage) => garage.selectedAddress)
        .distinct()
        .switchMap(
          (bike) => bike == null
              ? Stream.value(const <MissedRide>[])
              : _local.watch(bike: bike),
        ),
  );

  @override
  ResultFuture<void> markPrompted({required int id}) =>
      guard(() => _local.markPrompted(id: id));

  @override
  ResultFuture<void> record({required int id}) =>
      guard(() => _local.record(id: id));

  @override
  ResultFuture<void> dismiss({required int id}) =>
      guard(() => _local.dismiss(id: id));
}
