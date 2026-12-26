import 'package:freezed_annotation/freezed_annotation.dart';

part 'crash_motion.freezed.dart';

@freezed
abstract class CrashMotion with _$CrashMotion {
  const factory CrashMotion({required int atMs, required double deviationG}) =
      _CrashMotion;
}
