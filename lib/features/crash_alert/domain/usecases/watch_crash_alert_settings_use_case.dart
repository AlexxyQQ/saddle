import 'package:injectable/injectable.dart';

import '../entities/crash_alert_settings.dart';
import '../repositories/crash_alert_repository.dart';

@lazySingleton
class WatchCrashAlertSettingsUseCase {
  const WatchCrashAlertSettingsUseCase({
    required ICrashAlertRepository repository,
  }) : _repository = repository;

  final ICrashAlertRepository _repository;

  Stream<CrashAlertSettings> call() => _repository.watchSettings();
}
