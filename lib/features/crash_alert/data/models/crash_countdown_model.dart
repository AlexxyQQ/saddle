import 'package:freezed_annotation/freezed_annotation.dart';

import '../../domain/entities/crash_countdown.dart';
import '../../domain/entities/crash_position.dart';

part 'crash_countdown_model.freezed.dart';
part 'crash_countdown_model.g.dart';

@freezed
abstract class CrashCountdownModel with _$CrashCountdownModel {
  const CrashCountdownModel._();

  const factory CrashCountdownModel({
    required int startedAtMs,
    required int deadlineMs,
    @Default(false) bool isTest,
    double? latitude,
    double? longitude,
    int? positionAtMs,
  }) = _CrashCountdownModel;

  factory CrashCountdownModel.fromJson(Map<String, dynamic> json) =>
      _$CrashCountdownModelFromJson(json);

  factory CrashCountdownModel.fromEntity({required CrashCountdown countdown}) =>
      CrashCountdownModel(
        startedAtMs: countdown.startedAtMs,
        deadlineMs: countdown.deadlineMs,
        isTest: countdown.isTest,
        latitude: countdown.position?.latitude,
        longitude: countdown.position?.longitude,
        positionAtMs: countdown.position?.atMs,
      );

  CrashCountdown toEntity() {
    final lat = latitude;
    final lon = longitude;
    return CrashCountdown(
      startedAtMs: startedAtMs,
      deadlineMs: deadlineMs,
      isTest: this.isTest,
      position: lat == null || lon == null
          ? null
          : CrashPosition(
              latitude: lat,
              longitude: lon,
              atMs: positionAtMs ?? startedAtMs,
            ),
    );
  }
}
