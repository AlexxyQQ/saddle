import 'package:freezed_annotation/freezed_annotation.dart';

part 'crash_position.freezed.dart';

@freezed
abstract class CrashPosition with _$CrashPosition {
  const factory CrashPosition({
    required double latitude,
    required double longitude,
    required int atMs,
    double? speedKmh,
  }) = _CrashPosition;
}
