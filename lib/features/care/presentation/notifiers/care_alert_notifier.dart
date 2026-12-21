import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/notification/domain/local_notifier.dart';
import '../../domain/entities/care_alert.dart';
import '../../domain/usecases/watch_care_alerts_use_case.dart';
import '../formatters/care_alert_content.dart';

@lazySingleton
class CareAlertNotifier {
  CareAlertNotifier({
    required WatchCareAlertsUseCase watchAlerts,
    required ILocalNotifier notifier,
  }) : _watchAlerts = watchAlerts,
       _notifier = notifier;

  final WatchCareAlertsUseCase _watchAlerts;
  final ILocalNotifier _notifier;
  StreamSubscription<CareAlert>? _alerts;

  void start() {
    _alerts ??= _watchAlerts().listen(
      (alert) => unawaited(_show(alert: alert)),
    );
  }

  Future<void> stop() async {
    final alerts = _alerts?.cancel();
    _alerts = null;
    await alerts;
  }

  Future<void> _show({required CareAlert alert}) async {
    try {
      await _notifier.show(
        id: alert.notificationId,
        title: alert.title,
        body: alert.body,
      );
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Care notification failed',
        error: error,
        stackTrace: stack,
      );
    }
  }
}
