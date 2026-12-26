import 'package:freezed_annotation/freezed_annotation.dart';

import 'crash_position.dart';

part 'crash_countdown.freezed.dart';

@freezed
abstract class CrashCountdown with _$CrashCountdown {
  const CrashCountdown._();

  const factory CrashCountdown({
    required int startedAtMs,
    required int deadlineMs,
    @Default(false) bool isTest,
    CrashPosition? position,
  }) = _CrashCountdown;

  static const Duration length = Duration(seconds: 60);

  int remainingMs({required int nowMs}) =>
      (deadlineMs - nowMs).clamp(0, length.inMilliseconds);

  int remainingSeconds({required int nowMs}) =>
      (remainingMs(nowMs: nowMs) / 1000).ceil();

  double fractionLeft({required int nowMs}) =>
      remainingMs(nowMs: nowMs) / length.inMilliseconds;

  bool hasExpired({required int nowMs}) => nowMs >= deadlineMs;
}
