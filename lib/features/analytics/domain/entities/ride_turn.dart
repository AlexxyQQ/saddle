import 'package:freezed_annotation/freezed_annotation.dart';

part 'ride_turn.freezed.dart';

@freezed
abstract class RideTurn with _$RideTurn {
  const factory RideTurn({
    required int t,
    required String instruction,
    required String maneuver,
    required int distanceToTurnM,
    required int distanceLeftM,
  }) = _RideTurn;
}
