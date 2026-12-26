import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/presentation/failure_text.dart';
import '../../domain/entities/crash_alert_settings.dart';

part 'crash_alert_state.freezed.dart';

@freezed
abstract class CrashAlertState with _$CrashAlertState {
  const CrashAlertState._();

  const factory CrashAlertState({
    @Default(true) bool loading,
    @Default(false) bool saving,
    @Default(CrashAlertSettings()) CrashAlertSettings settings,
    Failure? failure,
  }) = _CrashAlertState;

  bool get enabled => settings.enabled;

  String? get errorText => failure?.displayText;

  bool get canTest => settings.enabled && !saving;
}
