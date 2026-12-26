import 'package:injectable/injectable.dart';

import '../entities/crash_alert_status.dart';
import '../services/crash_alert_service.dart';

@lazySingleton
class WatchCrashAlertStatusUseCase {
  const WatchCrashAlertStatusUseCase({required ICrashAlertService service})
    : _service = service;

  final ICrashAlertService _service;

  Stream<CrashAlertStatus> call() => _service.status;
}
