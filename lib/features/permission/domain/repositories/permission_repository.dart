import '../../../../core/error/typedef.dart';
import '../enums/app_permission.dart';
import '../enums/app_permission_status.dart';

abstract interface class IPermissionRepository {
  ResultFuture<AppPermissionStatus> check({required AppPermission permission});

  ResultFuture<AppPermissionStatus> request({
    required AppPermission permission,
  });

  ResultFuture<bool> openSettings();

  ResultFuture<bool> isLocationServiceEnabled();

  ResultFuture<bool> openLocationSettings();
}
