import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/service_vehicle_kind.dart';
import 'service_entry.dart';

part 'service_plan.freezed.dart';

@freezed
abstract class ServicePlan with _$ServicePlan {
  const ServicePlan._();

  const factory ServicePlan({
    required ServiceVehicleKind vehicle,
    required int intervalKm,
    required int intervalMonths,
    @Default(<ServiceEntry>[]) List<ServiceEntry> entries,
    @Default(false) bool detailsMissing,
  }) = _ServicePlan;

  ServiceEntry? get next => entries.where((entry) => entry.isNext).firstOrNull;

  List<ServiceEntry> get completed =>
      entries.where((entry) => entry.status.isDone).toList();
}
