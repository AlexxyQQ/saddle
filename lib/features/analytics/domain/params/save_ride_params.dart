import 'package:freezed_annotation/freezed_annotation.dart';

import '../entities/ride_sample.dart';
import '../entities/ride_stop.dart';
import '../entities/ride_summary.dart';
import '../entities/ride_turn.dart';
import '../entities/route_point.dart';

part 'save_ride_params.freezed.dart';

@freezed
abstract class SaveRideParams with _$SaveRideParams {
  const factory SaveRideParams({
    required RideSummary summary,
    required List<RideSample> samples,
    required bool demo,
    @Default(<RideTurn>[]) List<RideTurn> turns,
    @Default(<RoutePoint>[]) List<RoutePoint> route,
    @Default(<RideStop>[]) List<RideStop> stops,
    String? bike,
    String? fromPlace,
    String? toPlace,
  }) = _SaveRideParams;
}
