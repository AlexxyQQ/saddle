import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/music_layout.dart';
import '../enums/vehicle_nav_layout.dart';

part 'vehicle_capabilities.freezed.dart';

@freezed
abstract class VehicleCapabilities with _$VehicleCapabilities {
  const factory VehicleCapabilities({
    required bool music,
    required bool weather,
    required bool location,
    required bool socialCounts,
    required bool smsSender,
    required VehicleNavLayout navigation,
    @Default(true) bool fuel,
    @Default(false) bool battery,
    @Default(false) bool gear,
    @Default(false) bool rideMode,
    @Default(false) bool leanAngle,
    @Default(false) bool lapTimer,
    @Default(false) bool birthday,
    @Default(false) bool findMe,
    @Default(MusicLayout.none) MusicLayout musicLayout,
    @Default(false) bool socialFrame,
    @Default(false) bool brightness,
    @Default(false) bool ancsControl,
    @Default(false) bool disconnectFrame,
    @Default(false) bool tyrePressure,
    @Default(false) bool unreadCount,
    @Default(false) bool warningLamps,
  }) = _VehicleCapabilities;
}
