import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../entities/crash_alert_settings.dart';
import '../repositories/crash_alert_repository.dart';

@lazySingleton
class GetCrashAlertSettingsUseCase {
  const GetCrashAlertSettingsUseCase({
    required ICrashAlertRepository repository,
  }) : _repository = repository;

  final ICrashAlertRepository _repository;

  ResultFuture<CrashAlertSettings> call() => _repository.settings();
}
