import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/crash_alert_status.dart';
import '../../domain/enums/crash_phase.dart';

part 'crash_countdown_state.freezed.dart';

@freezed
abstract class CrashCountdownState with _$CrashCountdownState {
  const CrashCountdownState._();

  const factory CrashCountdownState({
    @Default(CrashAlertStatus()) CrashAlertStatus status,
    @Default(0) int nowMs,
  }) = _CrashCountdownState;

  CrashPhase get phase => status.phase;

  bool get visible => phase.isActive;

  int get secondsLeft => status.countdown?.remainingSeconds(nowMs: nowMs) ?? 0;

  double get fractionLeft => status.countdown?.fractionLeft(nowMs: nowMs) ?? 0;
}
