import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/notification/domain/notification_permission_api.dart';
import 'package:saddle/core/storage/key_value_stores.dart';
import 'package:saddle/features/permission/data/data_sources/listener_access_data_source.dart';
import 'package:saddle/features/permission/data/data_sources/permission_platform_data_source.dart';
import 'package:saddle/features/permission/data/repositories/permission_repository_impl.dart';
import 'package:saddle/features/permission/data/repositories/permission_skip_repository_impl.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';
import 'package:saddle/features/permission/domain/enums/app_permission_status.dart';

class _MockPlatform extends Mock implements IPermissionPlatformDataSource {}

class _MockNotifications extends Mock implements INotificationPermissionApi {}

class _MockPrefs extends Mock implements IPreferencesStore {}

class _MockListenerAccess extends Mock implements IListenerAccessDataSource {}

void main() {
  setUpAll(() => registerFallbackValue(AppPermission.location));

  group('PermissionRepositoryImpl', () {
    late _MockPlatform platform;
    late _MockNotifications notifications;
    late _MockListenerAccess listenerAccess;
    late PermissionRepositoryImpl repository;

    setUp(() {
      platform = _MockPlatform();
      notifications = _MockNotifications();
      listenerAccess = _MockListenerAccess();
      when(() => listenerAccess.isSupported).thenReturn(true);
      repository = PermissionRepositoryImpl(
        platform: platform,
        notifications: notifications,
        listenerAccess: listenerAccess,
      );
    });

    group('notification listener', () {
      test('check asks the native listener state', () async {
        when(listenerAccess.isEnabled).thenAnswer((_) async => true);

        final result = await repository.check(
          permission: AppPermission.notificationListener,
        );

        expect(result.getRight().toNullable(), AppPermissionStatus.granted);
        verifyNever(
          () => platform.status(permission: any(named: 'permission')),
        );
      });

      test('request opens the listener settings while access is off', () async {
        when(listenerAccess.isEnabled).thenAnswer((_) async => false);
        when(listenerAccess.openSettings).thenAnswer((_) async {});

        final result = await repository.request(
          permission: AppPermission.notificationListener,
        );

        expect(result.getRight().toNullable(), AppPermissionStatus.denied);
        verify(listenerAccess.openSettings).called(1);
      });

      test('request does not reopen settings once granted', () async {
        when(listenerAccess.isEnabled).thenAnswer((_) async => true);

        await repository.request(
          permission: AppPermission.notificationListener,
        );

        verifyNever(listenerAccess.openSettings);
      });

      test('is restricted where the platform has no listener', () async {
        when(() => listenerAccess.isSupported).thenReturn(false);

        final result = await repository.check(
          permission: AppPermission.notificationListener,
        );

        expect(result.getRight().toNullable(), AppPermissionStatus.restricted);
      });

      test('a channel failure becomes a Failure', () async {
        when(
          listenerAccess.isEnabled,
        ).thenThrow(const UnknownException(debugMessage: 'boom'));

        final result = await repository.check(
          permission: AppPermission.notificationListener,
        );

        expect(result.isLeft(), isTrue);
      });
    });

    test('check returns the platform status', () async {
      when(
        () => platform.status(permission: AppPermission.location),
      ).thenAnswer((_) async => AppPermissionStatus.permanentlyDenied);

      final result = await repository.check(permission: AppPermission.location);

      expect(
        result,
        const Right<Failure, AppPermissionStatus>(
          AppPermissionStatus.permanentlyDenied,
        ),
      );
    });

    test('request returns the platform result', () async {
      when(
        () => platform.request(permission: AppPermission.contacts),
      ).thenAnswer((_) async => AppPermissionStatus.limited);

      final result = await repository.request(
        permission: AppPermission.contacts,
      );

      expect(result.getRight().toNullable(), AppPermissionStatus.limited);
    });

    test('notification request delegates to the notification module', () async {
      when(notifications.requestPermission).thenAnswer((_) async => true);

      final result = await repository.request(
        permission: AppPermission.notification,
      );

      expect(result.getRight().toNullable(), AppPermissionStatus.granted);
      verify(notifications.requestPermission).called(1);
      verifyNever(() => platform.request(permission: any(named: 'permission')));
    });

    test('a refused notification request asks the OS why', () async {
      when(notifications.requestPermission).thenAnswer((_) async => false);
      when(
        () => platform.status(permission: AppPermission.notification),
      ).thenAnswer((_) async => AppPermissionStatus.permanentlyDenied);

      final result = await repository.request(
        permission: AppPermission.notification,
      );

      expect(
        result.getRight().toNullable(),
        AppPermissionStatus.permanentlyDenied,
      );
    });

    test('notification check is granted by the notification module', () async {
      when(notifications.isPermissionGranted).thenAnswer((_) async => true);

      final result = await repository.check(
        permission: AppPermission.notification,
      );

      expect(result.getRight().toNullable(), AppPermissionStatus.granted);
      verifyNever(() => platform.status(permission: any(named: 'permission')));
    });

    group('location', () {
      test('check reports the real permission while GPS is off', () async {
        when(
          () => platform.status(permission: AppPermission.location),
        ).thenAnswer((_) async => AppPermissionStatus.granted);
        when(platform.isLocationServiceEnabled).thenAnswer((_) async => false);

        final result = await repository.check(
          permission: AppPermission.location,
        );

        expect(result.getRight().toNullable(), AppPermissionStatus.granted);
        verifyNever(platform.isLocationServiceEnabled);
      });

      test('request never opens the location settings', () async {
        when(
          () => platform.request(permission: AppPermission.location),
        ).thenAnswer((_) async => AppPermissionStatus.denied);

        await repository.request(permission: AppPermission.location);

        verifyNever(platform.openLocationSettings);
      });

      test('service status is a separate question', () async {
        when(platform.isLocationServiceEnabled).thenAnswer((_) async => false);
        when(platform.openLocationSettings).thenAnswer((_) async => true);

        final enabled = await repository.isLocationServiceEnabled();
        final opened = await repository.openLocationSettings();

        expect(enabled.getRight().toNullable(), isFalse);
        expect(opened.getRight().toNullable(), isTrue);
      });
    });

    test('platform errors become a Failure', () async {
      when(
        () => platform.request(permission: AppPermission.contacts),
      ).thenThrow(PlatformException(code: 'boom'));

      final result = await repository.request(
        permission: AppPermission.contacts,
      );

      expect(result.isLeft(), isTrue);
    });
  });

  group('PermissionSkipRepositoryImpl', () {
    late _MockPrefs prefs;
    late PermissionSkipRepositoryImpl repository;

    setUp(() {
      prefs = _MockPrefs();
      repository = PermissionSkipRepositoryImpl(prefs: prefs);
    });

    test('reads the per-permission flag', () {
      when(
        () => prefs.getBool(key: 'permission.skipped.location'),
      ).thenReturn(true);
      when(
        () => prefs.getBool(key: 'permission.skipped.phone'),
      ).thenReturn(null);

      expect(repository.isSkipped(permission: AppPermission.location), isTrue);
      expect(repository.isSkipped(permission: AppPermission.phone), isFalse);
    });

    test('markSkipped persists in preferences', () async {
      when(
        () => prefs.setBool(key: 'permission.skipped.location', value: true),
      ).thenAnswer((_) async {});

      final result = await repository.markSkipped(
        permission: AppPermission.location,
      );

      expect(result.isRight(), isTrue);
    });

    test('storage errors become a Failure', () async {
      when(
        () => prefs.setBool(
          key: any(named: 'key'),
          value: any(named: 'value'),
        ),
      ).thenThrow(const StorageException());

      final result = await repository.markSkipped(
        permission: AppPermission.location,
      );

      expect(result.getLeft().toNullable()?.type, FailureType.storage);
    });
  });

  group('AppPermission', () {
    test('tryParse rejects unknown values', () {
      expect(AppPermission.tryParse('location'), AppPermission.location);
      expect(AppPermission.tryParse('/admin'), isNull);
      expect(AppPermission.tryParse(null), isNull);
    });
  });
}
