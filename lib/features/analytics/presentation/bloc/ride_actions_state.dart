import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../../../core/services/vehicle/domain/enums/ride_location_state.dart';
import '../enums/analytics_notice.dart';

part 'ride_actions_state.freezed.dart';

@freezed
abstract class RideActionsState with _$RideActionsState {
  const RideActionsState._();

  const factory RideActionsState({
    @Default(true) bool recordRides,
    @Default(false) bool recording,
    @Default(RideLocationState.off) RideLocationState location,
    @Default(0) double recordingDistanceM,
    @Default(false) bool exporting,
    @Default(false) bool hasSamples,
    AnalyticsNotice? notice,
    Failure? failure,
  }) = _RideActionsState;

  double get recordingDistanceKm => recordingDistanceM / 1000;

  bool get isWarning => notice != null;

  String? get message => notice?.message ?? failure?.displayText;
}
