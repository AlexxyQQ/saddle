import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';

import '../repositories/crash_alert_repository.dart';

@lazySingleton
class SetCrashAlertEnabledUseCase {
  const SetCrashAlertEnabledUseCase({required ICrashAlertRepository repository})
    : _repository = repository;

  final ICrashAlertRepository _repository;

  ResultFuture<void> call({required bool enabled}) =>
      _repository.setEnabled(enabled: enabled);
}
