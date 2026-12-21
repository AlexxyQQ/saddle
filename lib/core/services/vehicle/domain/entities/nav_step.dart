import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/maneuver.dart';

part 'nav_step.freezed.dart';

@freezed
abstract class NavStep with _$NavStep {
  const factory NavStep({
    required int distanceToTurnM,
    required int etaSeconds,
    required int distanceLeftM,
    required Maneuver maneuver,
    required String instruction,
    @Default(false) bool stopped,
  }) = _NavStep;
}
