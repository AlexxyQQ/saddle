import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/vehicle.dart';

part 'vehicle_model.freezed.dart';
part 'vehicle_model.g.dart';

@freezed
abstract class VehicleModel with _$VehicleModel {
  const VehicleModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory VehicleModel({
    required String id,
    required String name,
    required int rssi,
  }) = _VehicleModel;

  factory VehicleModel.fromJson(Map<String, dynamic> json) =>
      _$VehicleModelFromJson(json);

  Vehicle toEntity() => Vehicle(id: id, name: name, rssi: rssi);
}
