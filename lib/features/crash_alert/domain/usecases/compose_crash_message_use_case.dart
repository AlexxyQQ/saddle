import 'package:injectable/injectable.dart';

import '../services/crash_alert_service.dart';

@lazySingleton
class ComposeCrashMessageUseCase {
  const ComposeCrashMessageUseCase({required ICrashAlertService service})
    : _service = service;

  final ICrashAlertService _service;

  Future<void> call() => _service.composeMessage();
}
