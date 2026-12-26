import 'package:freezed_annotation/freezed_annotation.dart';

import '../entities/geo_point.dart';

part 'plan_route_params.freezed.dart';

@freezed
abstract class PlanRouteParams with _$PlanRouteParams {
  const factory PlanRouteParams({
    required GeoPoint from,
    required GeoPoint to,
  }) = _PlanRouteParams;
}
