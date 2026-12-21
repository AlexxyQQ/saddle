import 'package:flutter_test/flutter_test.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:saddle/features/permission/data/helpers/platform_permissions.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';

void main() {
  List<List<Permission>> alternatives(
    AppPermission permission, {
    required bool isAndroid,
  }) => PlatformPermissions.alternativesFor(
    permission: permission,
    isAndroid: isAndroid,
  );

  test('every available permission maps to a platform permission', () {
    for (final permission in AppPermission.values) {
      for (final isAndroid in [true, false]) {
        if (!permission.isAvailable(isAndroid: isAndroid) ||
            permission == AppPermission.notificationListener) {
          continue;
        }
        final mapped = alternatives(permission, isAndroid: isAndroid);
        expect(mapped, isNotEmpty, reason: '$permission android=$isAndroid');
        expect(mapped.every((group) => group.isNotEmpty), isTrue);
      }
    }
  });

  test('notification listener access is not a runtime permission', () {
    for (final isAndroid in [true, false]) {
      expect(
        alternatives(AppPermission.notificationListener, isAndroid: isAndroid),
        isEmpty,
      );
    }
    expect(
      AppPermission.notificationListener.isAvailable(isAndroid: false),
      isFalse,
    );
  });

  group('bluetooth', () {
    test('Android offers the legacy and the Android 12+ permissions', () {
      expect(alternatives(AppPermission.bluetooth, isAndroid: true), [
        [Permission.bluetooth],
        [Permission.bluetoothScan, Permission.bluetoothConnect],
      ]);
    });

    test('iOS has a single bluetooth permission', () {
      expect(alternatives(AppPermission.bluetooth, isAndroid: false), [
        [Permission.bluetooth],
      ]);
    });
  });

  test('simple permissions map one to one', () {
    expect(alternatives(AppPermission.contacts, isAndroid: true), [
      [Permission.contacts],
    ]);
    expect(alternatives(AppPermission.location, isAndroid: true), [
      [Permission.locationWhenInUse],
    ]);
    expect(alternatives(AppPermission.location, isAndroid: false), [
      [Permission.locationWhenInUse],
      [Permission.locationAlways],
    ]);
  });

  test('a permission the platform lacks maps to nothing', () {
    for (final permission in [
      AppPermission.phone,
      AppPermission.sms,
      AppPermission.callLog,
      AppPermission.background,
    ]) {
      expect(alternatives(permission, isAndroid: false), isEmpty);
    }
  });

  test('call history is requested with the phone group on Android', () {
    expect(AppPermission.callLog.requestGroup, AppPermission.phone);
    expect(alternatives(AppPermission.callLog, isAndroid: true), [
      [Permission.phone],
      [Permission.phone, Permission.contacts],
    ]);
  });

  test('phone asks for contacts too, but phone alone is enough', () {
    final mapped = alternatives(AppPermission.phone, isAndroid: true);
    expect(mapped.first, [Permission.phone]);
    expect(mapped.expand((group) => group), contains(Permission.contacts));
  });

  test('background run asks for the battery optimisation exemption', () {
    expect(alternatives(AppPermission.background, isAndroid: true), [
      [Permission.ignoreBatteryOptimizations],
    ]);
  });
}
