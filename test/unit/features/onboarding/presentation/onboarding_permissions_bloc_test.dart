import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/onboarding/presentation/bloc/permissions/onboarding_permissions_bloc.dart';
import 'package:saddle/features/onboarding/presentation/enums/cluster_hotspot_tone.dart';
import 'package:saddle/features/onboarding/presentation/enums/permissions_cta_action.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';
import 'package:saddle/features/permission/domain/enums/app_permission_status.dart';
import 'package:saddle/features/permission/domain/usecases/check_permission_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/open_permission_settings_use_case.dart';
import 'package:saddle/features/permission/domain/usecases/request_permission_use_case.dart';

class MockCheck extends Mock implements CheckPermissionUseCase {}

class MockRequest extends Mock implements RequestPermissionUseCase {}

class MockOpenSettings extends Mock implements OpenPermissionSettingsUseCase {}

void main() {
  late MockCheck check;
  late MockRequest request;
  late MockOpenSettings openSettings;
  late Map<AppPermission, AppPermissionStatus> os;

  setUpAll(() => registerFallbackValue(AppPermission.bluetooth));

  setUp(() {
    check = MockCheck();
    request = MockRequest();
    openSettings = MockOpenSettings();
    os = {
      for (final p in OnboardingPermissionsState.clusterOrder)
        p.requestGroup: AppPermissionStatus.denied,
    };
    when(() => check(permission: any(named: 'permission'))).thenAnswer(
      (invocation) async =>
          Right(os[invocation.namedArguments[#permission] as AppPermission]!),
    );
    when(() => request(permission: any(named: 'permission'))).thenAnswer((
      invocation,
    ) async {
      final permission =
          invocation.namedArguments[#permission] as AppPermission;
      os[permission.requestGroup] = AppPermissionStatus.granted;
      return const Right(AppPermissionStatus.granted);
    });
    when(openSettings.call).thenAnswer((_) async => const Right(true));
  });

  OnboardingPermissionsBloc build({bool isAndroid = true}) =>
      OnboardingPermissionsBloc(
        check: check,
        request: request,
        openSettings: openSettings,
        isAndroid: isAndroid,
      );

  blocTest<OnboardingPermissionsBloc, OnboardingPermissionsState>(
    'reads every cluster permission once per request group',
    build: build,
    act: (bloc) => bloc.add(const OnboardingPermissionsStarted()),
    verify: (bloc) {
      expect(
        bloc.state.items.map((i) => i.permission),
        OnboardingPermissionsState.clusterOrder,
      );
      expect(bloc.state.remaining, 7);
      verify(() => check(permission: AppPermission.phone)).called(1);
      verifyNever(() => check(permission: AppPermission.callLog));
    },
  );

  blocTest<OnboardingPermissionsBloc, OnboardingPermissionsState>(
    'phone-only permissions are unavailable on iOS',
    build: () => build(isAndroid: false),
    act: (bloc) => bloc.add(const OnboardingPermissionsStarted()),
    verify: (bloc) {
      final state = bloc.state;
      expect(state.remaining, 3);
      expect(
        state.itemFor(permission: AppPermission.sms).tone,
        ClusterHotspotTone.unavailable,
      );
      verifyNever(() => check(permission: AppPermission.sms));
    },
  );

  blocTest<OnboardingPermissionsBloc, OnboardingPermissionsState>(
    'requesting one permission also grants its request group',
    build: build,
    act: (bloc) async {
      bloc.add(const OnboardingPermissionsStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(
        const OnboardingPermissionRequested(permission: AppPermission.callLog),
      );
    },
    verify: (bloc) {
      final state = bloc.state;
      expect(state.lastChanged, AppPermission.callLog);
      expect(
        state.itemFor(permission: AppPermission.phone).status,
        AppPermissionStatus.granted,
      );
      expect(state.remaining, 5);
    },
  );

  blocTest<OnboardingPermissionsBloc, OnboardingPermissionsState>(
    'allowing all asks each group once and then lets the rider continue',
    build: build,
    act: (bloc) async {
      bloc.add(const OnboardingPermissionsStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(const OnboardingPermissionsAllRequested());
    },
    verify: (bloc) {
      expect(bloc.state.remaining, 0);
      expect(bloc.state.ctaAction, PermissionsCtaAction.proceed);
      verify(() => request(permission: any(named: 'permission'))).called(6);
    },
  );

  blocTest<OnboardingPermissionsBloc, OnboardingPermissionsState>(
    'a blocked permission opens Settings instead of a prompt',
    build: build,
    setUp: () =>
        os[AppPermission.bluetooth] = AppPermissionStatus.permanentlyDenied,
    act: (bloc) async {
      bloc.add(const OnboardingPermissionsStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(
        const OnboardingPermissionRequested(
          permission: AppPermission.bluetooth,
        ),
      );
    },
    verify: (_) {
      verify(openSettings.call).called(1);
      verifyNever(() => request(permission: AppPermission.bluetooth));
    },
  );

  blocTest<OnboardingPermissionsBloc, OnboardingPermissionsState>(
    'an unreadable status offers a retry, not a way past',
    build: build,
    setUp: () => when(
      () => check(permission: any(named: 'permission')),
    ).thenAnswer((_) async => const Left(Failure.unknown())),
    act: (bloc) => bloc.add(const OnboardingPermissionsStarted()),
    verify: (bloc) {
      expect(bloc.state.showBlockingError, isTrue);
      expect(bloc.state.ctaAction, PermissionsCtaAction.retry);
    },
  );

  test('a denial after asking for all still lets the rider continue', () {
    const state = OnboardingPermissionsState(
      items: [
        ClusterPermissionItem(
          permission: AppPermission.sms,
          status: AppPermissionStatus.denied,
          isAvailable: true,
        ),
      ],
      hasRequestedAll: true,
    );
    expect(state.remaining, 1);
    expect(state.ctaAction, PermissionsCtaAction.proceed);
  });
}
