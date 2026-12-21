import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/vehicle_model.dart';
import 'paired_vehicle.dart';
import 'vehicle_profile.dart';

part 'garage_bike.freezed.dart';

@freezed
abstract class GarageBike with _$GarageBike {
  const GarageBike._();

  const factory GarageBike({
    required String address,
    required String name,
    required DateTime added,
    VehicleModel? model,
    @Default(false) bool detected,
    int? displayCode,
    String? bleName,
    @Default(VehicleProfile()) VehicleProfile profile,
  }) = _GarageBike;

  PairedVehicle get paired => PairedVehicle(
    address: address,
    name: name,
    model: model,
    detected: model != null && detected,
    bleName: bleName,
  );
}
