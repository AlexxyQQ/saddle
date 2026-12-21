import 'package:freezed_annotation/freezed_annotation.dart';

import 'ride_stop.dart';
import 'route_point.dart';

part 'ride_track.freezed.dart';

@freezed
abstract class RideTrack with _$RideTrack {
  const RideTrack._();

  const factory RideTrack({
    @Default(<RoutePoint>[]) List<RoutePoint> points,
    @Default(<RideStop>[]) List<RideStop> stops,
    @Default(0) double distanceM,
    @Default(false) bool stopped,
  }) = _RideTrack;

  bool get isEmpty => points.isEmpty;

  int get spanMs => points.length < 2 ? 0 : points.last.t - points.first.t;
}
