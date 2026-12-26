import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/vehicle_call_state.dart';

part 'phone_status.freezed.dart';

@freezed
abstract class PhoneStatus with _$PhoneStatus {
  const factory PhoneStatus({
    @Default(0) int batteryPercent,
    @Default(0) int signalLevel,
    @Default(0) int networkType,
    @Default(0) int missedCalls,
    @Default(0) int unreadMessages,
    @Default(VehicleCallState.idle) VehicleCallState callState,
  }) = _PhoneStatus;
}
