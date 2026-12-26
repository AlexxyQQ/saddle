import '../../models/crash_countdown_model.dart';
import '../../models/emergency_contact_model.dart';

abstract interface class ICrashAlertLocalDataSource {
  bool readEnabled();

  Future<void> writeEnabled({required bool enabled});

  Future<List<EmergencyContactModel>> readContacts();

  Future<void> writeContacts({required List<EmergencyContactModel> contacts});

  Future<CrashCountdownModel?> readCountdown();

  Future<void> writeCountdown({required CrashCountdownModel countdown});

  Future<void> clearCountdown();
}
