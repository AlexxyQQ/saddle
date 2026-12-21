import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../enums/app_permission.dart';
import '../enums/app_permission_status.dart';
import '../repositories/permission_repository.dart';

@lazySingleton
class RequestPermissionUseCase {
  const RequestPermissionUseCase({required IPermissionRepository repository})
    : _repository = repository;

  final IPermissionRepository _repository;

  ResultFuture<AppPermissionStatus> call({required AppPermission permission}) =>
      _repository.request(permission: permission);
}
