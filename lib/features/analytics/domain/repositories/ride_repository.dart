import '../../../../core/error/typedef.dart';
import '../../../../core/generic/domain/entities/page.dart';
import '../entities/ride_detail.dart';
import '../entities/ride_record.dart';
import '../params/ride_filter.dart';

abstract interface class IRideRepository {
  Stream<List<RideRecord>> watchRides();

  ResultFuture<PageResult<RideRecord>> page({
    required PageRequest page,
    required RideFilter filter,
  });

  ResultFuture<RideDetail> detail({required int id});

  ResultFuture<void> rename({required int id, required String? name});

  ResultFuture<void> setStarred({required int id, required bool starred});

  ResultFuture<void> delete({required int id});

  ResultFuture<void> addSamples();

  ResultFuture<void> deleteSamples();

  ResultFuture<bool> export();

  ResultFuture<bool> recordRides();

  ResultFuture<void> setRecordRides({required bool enabled});
}
