import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/paired_vehicle.dart';
import '../../domain/enums/vehicle_model.dart';

part 'paired_vehicle_model.freezed.dart';
part 'paired_vehicle_model.g.dart';

@freezed
abstract class PairedVehicleModel with _$PairedVehicleModel {
  const PairedVehicleModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory PairedVehicleModel({
    required String address,
    required String name,
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)
    VehicleModel? model,
    @Default(false) bool detected,
    @JsonKey(includeIfNull: false) String? bleName,
  }) = _PairedVehicleModel;

  factory PairedVehicleModel.fromJson(Map<String, dynamic> json) =>
      _$PairedVehicleModelFromJson(json);

  factory PairedVehicleModel.fromEntity({required PairedVehicle vehicle}) =>
      PairedVehicleModel(
        address: vehicle.address,
        name: vehicle.name,
        model: vehicle.model,
        detected: vehicle.detected,
        bleName: vehicle.bleName,
      );

  PairedVehicle toEntity() => PairedVehicle(
    address: address,
    name: name,
    model: model,
    detected: model != null && detected,
    bleName: bleName,
  );
}
