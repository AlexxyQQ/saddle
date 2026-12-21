import '../../../domain/entities/ride_record.dart';
import '../../../domain/entities/ride_sample.dart';
import '../../../domain/entities/ride_stop.dart';
import '../../../domain/entities/ride_turn.dart';
import '../../../domain/entities/route_point.dart';
import '../../../domain/helpers/ride_zone.dart';
import '../../../domain/params/ride_filter.dart';
import '../../../domain/params/save_ride_params.dart';

abstract interface class IRideLocalDataSource {
  Stream<List<RideRecord>> watchRides({required String? bike});

  Future<List<RideRecord>> rides({required String? bike});

  Future<List<RideRecord>> page({
    required RideFilter filter,
    required int offset,
    required int limit,
    required DateTime today,
    required RideZone zone,
  });

  Future<RideRecord?> ride({required int id});

  Future<List<RideSample>> samples({required int ride});

  Future<List<RideTurn>> turns({required int ride});

  Future<List<RoutePoint>> route({required int ride});

  Future<List<RideStop>> stops({required int ride});

  Future<int> save({required SaveRideParams params});

  Future<void> rename({required int id, required String? name});

  Future<void> setStarred({required int id, required bool starred});

  Future<void> delete({required int id});

  Future<void> deleteDemo();

  Future<void> adoptUnassigned({required String bike});
}
