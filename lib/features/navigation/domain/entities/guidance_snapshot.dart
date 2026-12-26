import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../enums/guidance_status.dart';
import 'geo_point.dart';
import 'nav_route.dart';
import 'place.dart';

part 'guidance_snapshot.freezed.dart';

@freezed
abstract class GuidanceSnapshot with _$GuidanceSnapshot {
  const GuidanceSnapshot._();

  const factory GuidanceSnapshot({
    @Default(GuidanceStatus.idle) GuidanceStatus status,
    NavRoute? route,
    Place? destination,
    NavStep? step,
    GeoPoint? position,
  }) = _GuidanceSnapshot;

  bool get active => status.isActive;
}
