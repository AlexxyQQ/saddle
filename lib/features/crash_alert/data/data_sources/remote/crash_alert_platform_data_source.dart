import '../../../domain/entities/crash_impact.dart';
import '../../../domain/entities/crash_motion.dart';
import '../../../domain/enums/crash_message_mode.dart';
import '../../../domain/enums/sms_delivery_status.dart';

abstract interface class ICrashAlertPlatformDataSource {
  bool get supported;

  CrashMessageMode get messageMode;

  Stream<CrashImpact> impacts();

  Stream<CrashMotion> motions();

  Stream<void> okPresses();

  Future<bool> setSampling({required bool on});

  Future<void> showAlert({
    required int deadlineMs,
    required String title,
    required String body,
    required String okLabel,
    required String endBody,
    required bool isTest,
  });

  Future<void> clearAlert();

  Future<bool> takeOkPressed();

  Future<SmsDeliveryStatus> sendSms({
    required String number,
    required String text,
  });

  Future<bool> composeSms({
    required List<String> numbers,
    required String text,
  });
}
