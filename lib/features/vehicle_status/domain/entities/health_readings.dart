import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/services/vehicle/domain/enums/vehicle_warning.dart';

part 'health_readings.freezed.dart';

@freezed
abstract class HealthReadings with _$HealthReadings {
  const HealthReadings._();

  const factory HealthReadings({
    Set<VehicleWarning>? warnings,
    int? serviceReminder,
    int? milCode,
    int? engineTempC,
    int? intakeTempC,
    double? batteryVolts,
    int? engineLoad,
    Duration? engineRunTime,
  }) = _HealthReadings;

  bool get engineWarningOn =>
      warnings?.contains(VehicleWarning.engineLamp) ?? false;

  int? get shownMilCode {
    final code = milCode;
    return code != null && (code != 0 || engineWarningOn) ? code : null;
  }

  bool get hasData =>
      warnings != null ||
      serviceReminder != null ||
      shownMilCode != null ||
      engineTempC != null ||
      intakeTempC != null ||
      batteryVolts != null ||
      engineLoad != null ||
      engineRunTime != null;
}
