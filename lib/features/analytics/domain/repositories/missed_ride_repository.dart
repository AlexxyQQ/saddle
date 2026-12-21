import '../../../../core/error/typedef.dart';
import '../entities/missed_ride.dart';

abstract interface class IMissedRideRepository {
  Stream<List<MissedRide>> watch();

  ResultFuture<void> markPrompted({required int id});

  ResultFuture<void> record({required int id});

  ResultFuture<void> dismiss({required int id});
}
