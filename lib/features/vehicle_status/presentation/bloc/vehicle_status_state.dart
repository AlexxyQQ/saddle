import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/health_readings.dart';
import '../../domain/entities/live_readings.dart';
import '../../domain/entities/track_readings.dart';
import '../../domain/entities/trip_readings.dart';
import '../../domain/entities/tyre_status.dart';
import '../../domain/entities/vehicle_status.dart';
import '../../domain/enums/status_view.dart';
import '../enums/vehicle_status_load.dart';

part 'vehicle_status_state.freezed.dart';

@freezed
abstract class VehicleStatusState with _$VehicleStatusState {
  const VehicleStatusState._();

  const factory VehicleStatusState({
    @Default(VehicleStatusLoad.loading) VehicleStatusLoad load,
    VehicleStatus? status,
    Failure? failure,
  }) = _VehicleStatusState;

  String? get errorText => failure?.displayText;

  StatusView? get view => status?.view;

  LiveReadings? get live => status?.live;

  HealthReadings? get health => status?.health;

  TyreStatus? get tyres => status?.tyres;

  TripReadings? get trips => status?.trips;

  TrackReadings? get track => status?.track;

  bool get canResetSession =>
      (status?.laps.isNotEmpty ?? false) || status?.maxLeanAngle != null;
}
