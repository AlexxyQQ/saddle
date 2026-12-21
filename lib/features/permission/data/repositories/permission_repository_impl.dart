import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';

import '../../../../core/services/notification/domain/notification_permission_api.dart';

import '../../domain/enums/app_permission.dart';
import '../../domain/enums/app_permission_status.dart';
import '../../domain/repositories/permission_repository.dart';
import '../data_sources/listener_access_data_source.dart';
import '../data_sources/permission_platform_data_source.dart';

@LazySingleton(as: IPermissionRepository)
class PermissionRepositoryImpl implements IPermissionRepository {
  PermissionRepositoryImpl({
    required INotificationPermissionApi notifications,

    required IPermissionPlatformDataSource platform,
    required IListenerAccessDataSource listenerAccess,
  }) : _notifications = notifications,

       _platform = platform,
       _listenerAccess = listenerAccess;

  final IPermissionPlatformDataSource _platform;
  final IListenerAccessDataSource _listenerAccess;

  final INotificationPermissionApi _notifications;

  @override
  ResultFuture<AppPermissionStatus> check({
    required AppPermission permission,
  }) => guard(() async {
    if (permission == AppPermission.notificationListener) {
      return _listenerStatus();
    }
    if (permission == AppPermission.notification &&
        await _notifications.isPermissionGranted()) {
      return AppPermissionStatus.granted;
    }

    return _platform.status(permission: permission);
  });

  @override
  ResultFuture<AppPermissionStatus> request({
    required AppPermission permission,
  }) => guard(() async {
    if (permission == AppPermission.notificationListener) {
      if (_listenerAccess.isSupported && !await _listenerAccess.isEnabled()) {
        await _listenerAccess.openSettings();
      }
      return _listenerStatus();
    }
    if (permission == AppPermission.notification) {
      if (await _notifications.requestPermission()) {
        return AppPermissionStatus.granted;
      }
      return _platform.status(permission: permission);
    }

    return _platform.request(permission: permission);
  });

  Future<AppPermissionStatus> _listenerStatus() async {
    if (!_listenerAccess.isSupported) {
      return AppPermissionStatus.restricted;
    }
    return await _listenerAccess.isEnabled()
        ? AppPermissionStatus.granted
        : AppPermissionStatus.denied;
  }

  @override
  ResultFuture<bool> openSettings() => guard(_platform.openAppSettings);

  @override
  ResultFuture<bool> isLocationServiceEnabled() =>
      guard(_platform.isLocationServiceEnabled);

  @override
  ResultFuture<bool> openLocationSettings() =>
      guard(_platform.openLocationSettings);
}
