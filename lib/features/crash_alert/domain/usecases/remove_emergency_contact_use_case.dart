import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';

import '../repositories/crash_alert_repository.dart';

@lazySingleton
class RemoveEmergencyContactUseCase {
  const RemoveEmergencyContactUseCase({
    required ICrashAlertRepository repository,
  }) : _repository = repository;

  final ICrashAlertRepository _repository;

  ResultFuture<void> call({required String id}) =>
      _repository.removeContact(id: id);
}
