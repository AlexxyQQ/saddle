import 'package:injectable/injectable.dart';

import '../entities/care_alert.dart';
import '../services/care_monitor.dart';

@lazySingleton
class WatchCareAlertsUseCase {
  const WatchCareAlertsUseCase({required ICareMonitor monitor})
    : _monitor = monitor;

  final ICareMonitor _monitor;

  Stream<CareAlert> call() => _monitor.alerts;
}
