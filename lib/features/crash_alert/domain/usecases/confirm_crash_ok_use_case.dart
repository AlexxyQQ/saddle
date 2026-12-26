import 'package:injectable/injectable.dart';

import '../services/crash_alert_service.dart';

@lazySingleton
class ConfirmCrashOkUseCase {
  const ConfirmCrashOkUseCase({required ICrashAlertService service})
    : _service = service;

  final ICrashAlertService _service;

  Future<void> call() => _service.confirmOk();
}
