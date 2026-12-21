import 'package:drift/drift.dart';

import '../../../../core/storage/database/app_database.dart';
import '../../domain/entities/ride_record.dart';
import '../../domain/entities/ride_sample.dart';
import '../../domain/entities/ride_stop.dart';
import '../../domain/entities/ride_summary.dart';
import '../../domain/entities/ride_turn.dart';
import '../../domain/entities/route_point.dart';
import '../../domain/params/save_ride_params.dart';

abstract final class RideRows {
  static RideRecord record({required RideRow row}) => RideRecord(
    id: row.id,
    demo: row.demo,
    bike: row.bike,
    name: row.name,
    starred: row.starred,
    fromPlace: row.fromPlace,
    toPlace: row.toPlace,
    unconnected: row.unconnected,
    summary: RideSummary(
      start: row.start,
      end: row.endT,
      distanceM: row.distanceM ?? 0,
      durationS: row.durationS ?? 0,
      movingS: row.movingS ?? 0,
      maxSpeedKmh: row.maxSpeed ?? 0,
      avgMovingSpeedKmh: row.avgSpeed ?? 0,
      avgEconomy: row.avgEconomy,
      fuelUsed: row.fuelUsed,
      odometerStartTenths: row.odoStart,
      odometerEndTenths: row.odoEnd,
      speedBandS: ints(text: row.bands),
      hourS: ints(text: row.hours),
      mapsM: row.mapsM ?? 0,
      odometerM: row.odoM ?? 0,
      speedM: row.speedM ?? 0,
      navigatedS: row.navS ?? 0,
      gpsM: row.gpsM ?? 0,
    ),
  );

  static RidesTableCompanion ride({required SaveRideParams params}) {
    final s = params.summary;
    return RidesTableCompanion.insert(
      start: s.start,
      endT: s.end,
      demo: Value(params.demo),
      distanceM: Value(s.distanceM),
      durationS: Value(s.durationS),
      movingS: Value(s.movingS),
      maxSpeed: Value(s.maxSpeedKmh),
      avgSpeed: Value(s.avgMovingSpeedKmh),
      avgEconomy: Value(s.avgEconomy),
      fuelUsed: Value(s.fuelUsed),
      odoStart: Value(s.odometerStartTenths),
      odoEnd: Value(s.odometerEndTenths),
      bands: Value(s.speedBandS.join(',')),
      hours: Value(s.hourS.join(',')),
      mapsM: Value(s.mapsM),
      odoM: Value(s.odometerM),
      speedM: Value(s.speedM),
      navS: Value(s.navigatedS),
      gpsM: Value(s.gpsM),
      bike: Value(params.bike),
      fromPlace: Value(params.fromPlace),
      toPlace: Value(params.toPlace),
    );
  }

  static RideSample sample({required SampleRow row}) => RideSample(
    t: row.t,
    latitude: row.latitude,
    longitude: row.longitude,
    speedKmh: row.speed,
    odometerTenths: row.odo,
    tripTenths: row.trip,
    fuel: row.fuel,
    rangeKm: row.rangeKm,
    rpm: row.rpm,
    instantEconomy: row.instEco,
    averageEconomy: row.avgEco,
    navLeftM: row.navLeft,
  );

  static SamplesTableCompanion sampleRow({
    required int ride,
    required RideSample sample,
  }) => SamplesTableCompanion.insert(
    ride: ride,
    t: sample.t,
    latitude: Value(sample.latitude),
    longitude: Value(sample.longitude),
    speed: Value(sample.speedKmh),
    odo: Value(sample.odometerTenths),
    trip: Value(sample.tripTenths),
    fuel: Value(sample.fuel),
    rangeKm: Value(sample.rangeKm),
    rpm: Value(sample.rpm),
    instEco: Value(sample.instantEconomy),
    avgEco: Value(sample.averageEconomy),
    navLeft: Value(sample.navLeftM),
  );

  static RideTurn turn({required TurnRow row}) => RideTurn(
    t: row.t,
    instruction: row.instruction ?? '',
    maneuver: row.maneuver ?? '',
    distanceToTurnM: row.toTurn ?? 0,
    distanceLeftM: row.leftM ?? 0,
  );

  static TurnsTableCompanion turnRow({
    required int ride,
    required RideTurn turn,
  }) => TurnsTableCompanion.insert(
    ride: ride,
    t: turn.t,
    instruction: Value(turn.instruction),
    maneuver: Value(turn.maneuver),
    toTurn: Value(turn.distanceToTurnM),
    leftM: Value(turn.distanceLeftM),
  );

  static RoutePoint routePoint({required RoutePointRow row}) => RoutePoint(
    t: row.t,
    latitude: row.latitude,
    longitude: row.longitude,
    speedKmh: row.speed,
    accuracyM: row.accuracy,
  );

  static RoutePointsTableCompanion routePointRow({
    required int ride,
    required RoutePoint point,
  }) => RoutePointsTableCompanion.insert(
    ride: ride,
    t: point.t,
    latitude: point.latitude,
    longitude: point.longitude,
    speed: point.speedKmh,
    accuracy: Value(point.accuracyM),
  );

  static RideStop stop({required StopRow row}) => RideStop(
    start: row.start,
    end: row.endT,
    latitude: row.latitude,
    longitude: row.longitude,
  );

  static StopsTableCompanion stopRow({
    required int ride,
    required RideStop stop,
  }) => StopsTableCompanion.insert(
    ride: ride,
    start: stop.start,
    endT: stop.end,
    latitude: stop.latitude,
    longitude: stop.longitude,
  );

  static List<int> ints({required String? text}) =>
      (text ?? '').split(',').map(int.tryParse).whereType<int>().toList();
}
