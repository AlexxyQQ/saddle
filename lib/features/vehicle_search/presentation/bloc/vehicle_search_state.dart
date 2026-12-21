import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/vehicle_search_status.dart';
import '../enums/vehicle_search_phase_content.dart';

part 'vehicle_search_state.freezed.dart';

@freezed
abstract class VehicleSearchState with _$VehicleSearchState {
  const VehicleSearchState._();

  const factory VehicleSearchState({
    @Default(true) bool enabled,
    @Default(false) bool saving,
    @Default(VehicleSearchStatus()) VehicleSearchStatus status,
    Failure? failure,
  }) = _VehicleSearchState;

  String get statusText =>
      failure?.displayText ?? status.phase.status(vehicle: status.vehicleName);
}
