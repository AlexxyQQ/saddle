import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/vehicle_profile.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_specs.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../enums/service_vehicle_kind.dart';
import 'bike_reading.dart';
import 'care_record.dart';
import 'fill.dart';

part 'care_snapshot.freezed.dart';

@freezed
abstract class CareSnapshot with _$CareSnapshot {
  const CareSnapshot._();

  const factory CareSnapshot({
    @Default(<Fill>[]) List<Fill> fills,
    @Default(<CareRecord>[]) List<CareRecord> records,
    BikeReading? reading,
    int? liveOdometerTenths,
    @Default(false) bool ev,
    @Default(VehicleProfile()) VehicleProfile profile,
    VehicleModel? model,
  }) = _CareSnapshot;

  int? get odometerTenths => liveOdometerTenths ?? reading?.odometerTenths;

  VehicleSpecs get specs => model?.specs ?? VehicleSpecs.jupiter;

  ServiceVehicleKind get vehicle => ServiceVehicleKind.of(model: model, ev: ev);
}
