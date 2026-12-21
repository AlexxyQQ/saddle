import 'package:freezed_annotation/freezed_annotation.dart';

import 'ride_record.dart';
import 'ride_sample.dart';
import 'ride_stop.dart';
import 'ride_turn.dart';
import 'route_point.dart';

part 'ride_detail.freezed.dart';

@freezed
abstract class RideDetail with _$RideDetail {
  const RideDetail._();

  const factory RideDetail({
    required RideRecord record,
    required List<RideSample> samples,
    required List<RideTurn> turns,
    @Default(<RoutePoint>[]) List<RoutePoint> route,
    @Default(<RideStop>[]) List<RideStop> stops,
  }) = _RideDetail;

  List<RoutePoint> get mapRoute => route.isNotEmpty
      ? route
      : [
          for (final sample in samples)
            if ((sample.latitude, sample.longitude) case (
              final latitude?,
              final longitude?,
            ))
              RoutePoint(
                t: sample.t,
                latitude: latitude,
                longitude: longitude,
                speedKmh: (sample.speedKmh ?? 0).toDouble(),
              ),
        ];
}
