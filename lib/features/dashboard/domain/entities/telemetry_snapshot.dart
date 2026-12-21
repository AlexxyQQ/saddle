import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';

part 'telemetry_snapshot.freezed.dart';

@freezed
abstract class TelemetrySnapshot with _$TelemetrySnapshot {
  const TelemetrySnapshot._();

  const factory TelemetrySnapshot({
    required VehicleTelemetry telemetry,
    required DateTime savedAt,
  }) = _TelemetrySnapshot;

  Duration age({required DateTime now}) => now.difference(savedAt);
}
