import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/vehicle_model.dart';

part 'paired_vehicle.freezed.dart';

@freezed
abstract class PairedVehicle with _$PairedVehicle {
  const PairedVehicle._();

  const factory PairedVehicle({
    required String address,
    required String name,
    VehicleModel? model,
    @Default(false) bool detected,
    String? bleName,
  }) = _PairedVehicle;

  String get advertisedName => bleName ?? name;

  VehicleModel? get picked => detected ? null : model;

  VehicleModel? get detectedModel => detected ? model : null;
}
