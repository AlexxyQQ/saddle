import '../../../../core/error/typedef.dart';
import '../entities/parked_spot.dart';

abstract interface class IParkingRepository {
  ResultFuture<ParkedSpot?> lastParked();

  ResultFuture<ParkedSpot> recordParking();
}
