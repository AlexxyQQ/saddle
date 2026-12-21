import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../domain/entities/telemetry_snapshot.dart';

part 'vehicle_telemetry_model.freezed.dart';
part 'vehicle_telemetry_model.g.dart';

@freezed
abstract class VehicleTelemetryModel with _$VehicleTelemetryModel {
  const VehicleTelemetryModel._();

  // ignore: invalid_annotation_target
  @JsonSerializable(fieldRename: FieldRename.snake)
  const factory VehicleTelemetryModel({
    int? odometerTenths,
    int? fuelStep,
    int? averageEconomyKmpl,
    int? rangeKm,
    int? savedAt,
  }) = _VehicleTelemetryModel;

  factory VehicleTelemetryModel.fromJson(Map<String, dynamic> json) =>
      _$VehicleTelemetryModelFromJson(json);

  factory VehicleTelemetryModel.fromEntity({
    required VehicleTelemetry telemetry,
    DateTime? savedAt,
  }) => VehicleTelemetryModel(
    odometerTenths: telemetry.odometerTenths,
    fuelStep: telemetry.fuelStep,
    averageEconomyKmpl: telemetry.averageEconomyKmpl,
    rangeKm: telemetry.rangeKm,
    savedAt: savedAt?.millisecondsSinceEpoch,
  );

  bool get isEmpty =>
      odometerTenths == null &&
      fuelStep == null &&
      averageEconomyKmpl == null &&
      rangeKm == null;

  VehicleTelemetry toEntity() => VehicleTelemetry(
    odometerTenths: odometerTenths,
    fuelStep: fuelStep,
    averageEconomyKmpl: averageEconomyKmpl,
    rangeKm: rangeKm,
  );

  TelemetrySnapshot? toSnapshot() {
    final at = savedAt;
    return at == null || isEmpty
        ? null
        : TelemetrySnapshot(
            telemetry: toEntity(),
            savedAt: DateTime.fromMillisecondsSinceEpoch(at),
          );
  }
}
