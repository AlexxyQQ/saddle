import 'package:freezed_annotation/freezed_annotation.dart';

import '../enums/crash_message_mode.dart';
import '../enums/crash_phase.dart';
import 'contact_delivery.dart';
import 'crash_countdown.dart';

part 'crash_alert_status.freezed.dart';

@freezed
abstract class CrashAlertStatus with _$CrashAlertStatus {
  const CrashAlertStatus._();

  const factory CrashAlertStatus({
    @Default(CrashPhase.idle) CrashPhase phase,
    @Default(CrashMessageMode.silentSms) CrashMessageMode messageMode,
    @Default(false) bool isTest,
    @Default(false) bool composerFailed,
    CrashCountdown? countdown,
    @Default(<ContactDelivery>[]) List<ContactDelivery> deliveries,
    String? smsBody,
  }) = _CrashAlertStatus;

  bool get hasFailures => deliveries.any((d) => d.status.isFailure);

  bool get allSent =>
      deliveries.isNotEmpty && deliveries.every((d) => d.status.isSent);
}
