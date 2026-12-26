import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/enums/maneuver.dart';

part 'route_maneuver.freezed.dart';

@freezed
abstract class RouteManeuver with _$RouteManeuver {
  const factory RouteManeuver({
    required Maneuver maneuver,
    required String instruction,
    required int beginIndex,
    required int lengthM,
    required int durationS,
  }) = _RouteManeuver;
}
