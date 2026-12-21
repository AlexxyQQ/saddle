import 'package:freezed_annotation/freezed_annotation.dart';

part 'motion_span.freezed.dart';

@freezed
abstract class MotionSpan with _$MotionSpan {
  const factory MotionSpan({
    required int from,
    required int to,
    required bool moving,
  }) = _MotionSpan;
}
