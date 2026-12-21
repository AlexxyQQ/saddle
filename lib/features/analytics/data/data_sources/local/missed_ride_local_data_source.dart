import '../../../domain/entities/missed_ride.dart';
import '../../../domain/entities/odometer_mark.dart';

abstract interface class IMissedRideLocalDataSource {
  Stream<List<MissedRide>> watch({required String bike});

  Future<OdometerMark?> mark({required String bike});

  Future<void> saveMark({required OdometerMark mark});

  Future<void> recordGap({
    required OdometerMark from,
    required OdometerMark to,
  });

  Future<void> markPrompted({required int id});

  Future<void> record({required int id});

  Future<void> dismiss({required int id});
}
