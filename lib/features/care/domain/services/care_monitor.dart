import '../entities/care_alert.dart';

abstract interface class ICareMonitor {
  Stream<CareAlert> get alerts;

  void start();

  Future<void> stop();

  Future<void> dispose();
}
