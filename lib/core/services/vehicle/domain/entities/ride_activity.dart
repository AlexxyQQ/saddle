import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/ride_location_state.dart';

part 'ride_activity.freezed.dart';

@freezed
abstract class RideActivity with _$RideActivity {
  const factory RideActivity({
    @Default(false) bool recording,
    @Default(RideLocationState.off) RideLocationState location,
  }) = _RideActivity;
}
