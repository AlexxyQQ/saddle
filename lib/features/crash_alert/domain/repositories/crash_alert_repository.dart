import '../../../../core/error/typedef.dart';
import '../entities/crash_alert_settings.dart';
import '../params/add_contact_params.dart';

abstract interface class ICrashAlertRepository {
  Stream<CrashAlertSettings> watchSettings();

  ResultFuture<CrashAlertSettings> settings();

  ResultFuture<void> setEnabled({required bool enabled});

  ResultFuture<void> addContact({required AddContactParams params});

  ResultFuture<void> removeContact({required String id});

  Future<void> dispose();
}
