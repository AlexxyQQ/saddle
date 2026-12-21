import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/missed_ride.dart';

part 'missed_ride_state.freezed.dart';

@freezed
abstract class MissedRideState with _$MissedRideState {
  const MissedRideState._();

  const factory MissedRideState({
    @Default(<MissedRide>[]) List<MissedRide> rides,
    @Default(<int>{}) Set<int> shown,
    @Default(false) bool busy,
    Failure? failure,
  }) = _MissedRideState;

  MissedRide? get current => rides.firstOrNull;

  MissedRide? get prompt {
    final ride = current;
    return ride == null || ride.prompted || busy || shown.contains(ride.id)
        ? null
        : ride;
  }

  bool get isVisible => current != null || failure != null;

  String? get errorText => failure?.displayText;
}
