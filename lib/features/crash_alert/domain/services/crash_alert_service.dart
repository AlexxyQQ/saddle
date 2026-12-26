import '../entities/crash_alert_status.dart';
import '../entities/crash_alert_texts.dart';

abstract interface class ICrashAlertService {
  CrashAlertStatus get current;

  Stream<CrashAlertStatus> get status;

  Future<void> start();

  void publishTexts({required CrashAlertTexts texts});

  Future<void> confirmOk();

  Future<void> startTest();

  Future<void> composeMessage();

  Future<void> dismiss();

  Future<void> dispose();
}
