import 'package:freezed_annotation/freezed_annotation.dart';

part 'crash_impact.freezed.dart';

@freezed
abstract class CrashImpact with _$CrashImpact {
  const factory CrashImpact({required int atMs, required double peakG}) =
      _CrashImpact;
}
