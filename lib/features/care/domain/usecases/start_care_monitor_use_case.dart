import 'package:injectable/injectable.dart';

import '../services/care_monitor.dart';

@lazySingleton
class StartCareMonitorUseCase {
  const StartCareMonitorUseCase({required ICareMonitor monitor})
    : _monitor = monitor;

  final ICareMonitor _monitor;

  void call() => _monitor.start();
}
