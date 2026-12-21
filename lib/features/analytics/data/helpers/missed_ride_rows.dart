import 'package:drift/drift.dart';

import '../../../../core/storage/database/app_database.dart';
import '../../domain/entities/missed_ride.dart';
import '../../domain/entities/odometer_mark.dart';

abstract final class MissedRideRows {
  static MissedRide missedRide({required MissedRideRow row}) => MissedRide(
    id: row.id,
    bike: row.bike,
    fromOdometerTenths: row.fromOdo,
    toOdometerTenths: row.toOdo,
    fromT: row.fromT,
    toT: row.toT,
    prompted: row.prompted,
  );

  static OdometerMark mark({required OdometerMarkRow row}) =>
      OdometerMark(bike: row.bike, odometerTenths: row.odo, t: row.t);

  static OdometerMarksTableCompanion markRow({required OdometerMark mark}) =>
      OdometerMarksTableCompanion.insert(
        bike: mark.bike,
        odo: mark.odometerTenths,
        t: mark.t,
      );

  static MissedRidesTableCompanion gapRow({
    required OdometerMark from,
    required OdometerMark to,
  }) => MissedRidesTableCompanion.insert(
    bike: to.bike,
    fromOdo: from.odometerTenths,
    toOdo: to.odometerTenths,
    fromT: from.t,
    toT: to.t,
  );

  static RidesTableCompanion ride({required MissedRide ride}) =>
      RidesTableCompanion.insert(
        start: ride.toT,
        endT: ride.toT,
        distanceM: Value(ride.distanceM),
        durationS: const Value(0),
        movingS: const Value(0),
        maxSpeed: const Value(0),
        avgSpeed: const Value(0),
        odoStart: Value(ride.fromOdometerTenths),
        odoEnd: Value(ride.toOdometerTenths),
        odoM: Value(ride.distanceM),
        bike: Value(ride.bike),
        unconnected: const Value(true),
      );
}
