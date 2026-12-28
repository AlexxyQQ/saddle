import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/router/app_router.dart';
import 'package:saddle/config/constants/paths/app_path.dart';
import 'package:saddle/features/app_settings/domain/entities/app_preferences.dart';
import 'package:saddle/features/app_settings/domain/usecases/get_app_preferences_use_case.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';
import 'package:saddle/features/permission/domain/enums/app_permission_status.dart';
import 'package:saddle/features/permission/domain/repositories/permission_repository.dart';
import 'package:saddle/features/permission/domain/repositories/permission_skip_repository.dart';
import 'package:saddle/features/permission/domain/usecases/check_permission_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/is_permission_skipped_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/mark_permission_skipped_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/open_permission_settings_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/request_permission_use_case.dart';
import 'package:saddle/features/permission/presentation/bloc/permission_bloc.dart';
import 'package:saddle/features/permission/presentation/views/screens/permission_screen.dart';

import '../../helpers/test_app.dart';

class _MockPermissions extends Mock implements IPermissionRepository {}

class _MockSkips extends Mock implements IPermissionSkipRepository {}

class _MockPreferences extends Mock implements GetAppPreferencesUseCase {}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 500));
  }
}

void main() {
  late _MockPermissions permissions;
  late _MockSkips skips;
  late GetIt locator;

  setUpAll(() {
    loadTestTranslations();
    registerFallbackValue(AppPermission.location);
  });

  setUp(() {
    permissions = _MockPermissions();
    skips = _MockSkips();
    final preferences = _MockPreferences();
    when(preferences.call).thenReturn(const AppPreferences());
    when(
      () => skips.isSkipped(permission: any(named: 'permission')),
    ).thenReturn(false);
    when(
      () => permissions.check(permission: AppPermission.location),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.denied));
    locator = GetIt.asNewInstance()
      ..registerSingleton<GetAppPreferencesUseCase>(preferences)
      ..registerFactory<PermissionBloc>(
        () => PermissionBloc(
          check: CheckPermissionUseCase(repository: permissions),
          request: RequestPermissionUseCase(repository: permissions),
          openSettings: OpenPermissionSettingsUseCase(repository: permissions),
          isSkipped: IsPermissionSkippedUseCase(repository: skips),
          markSkipped: MarkPermissionSkippedUseCase(repository: skips),
        ),
      );
  });

  Future<AppRouter> pumpDeepLink(WidgetTester tester) async {
    final router = AppRouter();
    await tester.pumpWidget(
      routerApp(
        router.config(
          deepLinkBuilder: (_) =>
              DeepLink.path(AppPaths.permissionPath('location')),
        ),
        locator: locator,
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('a denied request keeps the user on the permission screen', (
    tester,
  ) async {
    when(
      () => permissions.request(permission: AppPermission.location),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.denied));
    await pumpDeepLink(tester);

    await tester.tap(find.byKey(const Key('permission_continue_button')));
    await tester.pumpAndSettle();

    expect(find.byType(PermissionScreen), findsOneWidget);
    verify(
      () => permissions.request(permission: AppPermission.location),
    ).called(1);
  });

  testWidgets('a granted deep link falls back through splash to onboarding', (
    tester,
  ) async {
    when(
      () => permissions.request(permission: AppPermission.location),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.granted));
    final router = await pumpDeepLink(tester);
    expect(router.canPop(), isFalse);

    await tester.tap(find.byKey(const Key('permission_continue_button')));
    await _settle(tester);

    expect(find.byType(PermissionScreen), findsNothing);
    expect(router.stack.map((page) => page.name), [OnboardingRoute.name]);
  });

  testWidgets('a granted request on a pushed screen pops back', (tester) async {
    when(
      () => permissions.request(permission: AppPermission.location),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.granted));
    final router = AppRouter();
    await tester.pumpWidget(routerApp(router.config(), locator: locator));
    await _settle(tester);

    Object? result;
    unawaited(
      router
          .push<bool>(PermissionRoute(permission: 'location'))
          .then((value) => result = value),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('permission_continue_button')));
    await _settle(tester);

    expect(result, isTrue);
    expect(find.byType(PermissionScreen), findsNothing);
  });

  testWidgets('returning from settings re-checks and proceeds', (tester) async {
    await pumpDeepLink(tester);
    expect(find.byType(PermissionScreen), findsOneWidget);
    when(
      () => permissions.check(permission: AppPermission.location),
    ).thenAnswer((_) async => const Right(AppPermissionStatus.granted));

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);

    expect(find.byType(PermissionScreen), findsNothing);
    verify(
      () => permissions.check(permission: AppPermission.location),
    ).called(2);
  });
}
