import '../../../../core/error/typedef.dart';
import '../enums/app_permission.dart';

abstract interface class IPermissionSkipRepository {
  bool isSkipped({required AppPermission permission});

  ResultFuture<void> markSkipped({required AppPermission permission});
}
