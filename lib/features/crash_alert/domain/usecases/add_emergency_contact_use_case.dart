import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../params/add_contact_params.dart';
import '../repositories/crash_alert_repository.dart';

@lazySingleton
class AddEmergencyContactUseCase {
  const AddEmergencyContactUseCase({required ICrashAlertRepository repository})
    : _repository = repository;

  final ICrashAlertRepository _repository;

  ResultFuture<void> call({required AddContactParams params}) =>
      _repository.addContact(params: params);
}
