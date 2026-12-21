import 'package:injectable/injectable.dart';

import '../enums/app_permission.dart';
import '../repositories/permission_skip_repository.dart';

@lazySingleton
class IsPermissionSkippedUseCase {
  const IsPermissionSkippedUseCase({
    required IPermissionSkipRepository repository,
  }) : _repository = repository;

  final IPermissionSkipRepository _repository;

  bool call({required AppPermission permission}) =>
      _repository.isSkipped(permission: permission);
}
