import 'package:permission_handler/permission_handler.dart';

import '../../domain/enums/app_permission.dart';

abstract final class PlatformPermissions {
  static List<List<Permission>> alternativesFor({
    required AppPermission permission,
    required bool isAndroid,
  }) => switch (permission) {
    _ when !permission.isAvailable(isAndroid: isAndroid) => const [],
    AppPermission.notification => const [
      [Permission.notification],
    ],
    AppPermission.location =>
      isAndroid
          ? const [
              [Permission.locationWhenInUse],
            ]
          : const [
              [Permission.locationWhenInUse],
              [Permission.locationAlways],
            ],
    AppPermission.contacts => const [
      [Permission.contacts],
    ],
    AppPermission.bluetooth =>
      isAndroid
          ? const [
              [Permission.bluetooth],
              [Permission.bluetoothScan, Permission.bluetoothConnect],
            ]
          : const [
              [Permission.bluetooth],
            ],
    AppPermission.phone || AppPermission.callLog => const [
      [Permission.phone],
      [Permission.phone, Permission.contacts],
    ],
    AppPermission.sms => const [
      [Permission.sms],
    ],
    AppPermission.background => const [
      [Permission.ignoreBatteryOptimizations],
    ],
    AppPermission.notificationListener => const [],
  };
}
