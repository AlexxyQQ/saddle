import '../../domain/enums/app_permission.dart';
import '../../domain/enums/app_permission_status.dart';

abstract interface class IPermissionPlatformDataSource {
  Future<AppPermissionStatus> status({required AppPermission permission});

  Future<AppPermissionStatus> request({required AppPermission permission});

  Future<bool> isLocationServiceEnabled();

  Future<bool> openLocationSettings();

  Future<bool> openAppSettings();
}
