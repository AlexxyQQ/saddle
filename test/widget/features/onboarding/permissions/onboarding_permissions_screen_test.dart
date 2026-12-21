import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/config/constants/gen/locale_keys.g.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/onboarding/presentation/bloc/permissions/onboarding_permissions_bloc.dart';
import 'package:saddle/features/onboarding/presentation/views/screens/onboarding_permissions_screen.dart';
import 'package:saddle/features/permission/domain/enums/app_permission.dart';
import 'package:saddle/features/permission/domain/enums/app_permission_status.dart';

import '../../../helpers/test_app.dart';

class MockPermissionsBloc
    extends MockBloc<OnboardingPermissionsEvent, OnboardingPermissionsState>
    implements OnboardingPermissionsBloc {}

void main() {
  const order = OnboardingPermissionsState.clusterOrder;
  late MockPermissionsBloc bloc;
  late StreamController<OnboardingPermissionsState> updates;
  late RootStackRouter router;
  final cta = find.byKey(const Key('onboarding_permissions_cta'));
  final retry = find.byKey(const Key('onboarding_permissions_retry'));
  Finder dock({required AppPermission permission}) =>
      find.byKey(Key('onboarding_permission_${permission.name}'));

  List<ClusterPermissionItem> items({Set<AppPermission> granted = const {}}) =>
      [
        for (final permission in order)
          ClusterPermissionItem(
            permission: permission,
            isAvailable: true,
            status: granted.contains(permission)
                ? AppPermissionStatus.granted
                : AppPermissionStatus.denied,
          ),
      ];

  setUpAll(() {
    loadTestTranslations();
    registerFallbackValue(const OnboardingPermissionsStarted());
  });
  setUp(() {
    bloc = MockPermissionsBloc();
    updates = StreamController<OnboardingPermissionsState>();
  });
  tearDown(() => updates.close());

  Future<void> show({
    required WidgetTester tester,
    required OnboardingPermissionsState state,
    Size size = const Size(320, 568),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(bloc, updates.stream, initialState: state);
    router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: OnboardingPermissionsRoute.name,
          path: '/',
          builder: (_, _) => Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: true,
                textScaler: TextScaler.linear(scale),
              ),
              child: BlocProvider<OnboardingPermissionsBloc>.value(
                value: bloc,
                child: const OnboardingPermissionsScreen(),
              ),
            ),
          ),
        ),
        NamedRouteDef(
          name: OnboardingPairingRoute.name,
          path: '/pairing',
          builder: (_, _) => const SizedBox(),
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pump();
    await tester.pump();
  }

  Future<void> emit({
    required WidgetTester tester,
    required OnboardingPermissionsState state,
  }) async {
    updates.add(state);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('the initial load blocks every action', (tester) async {
    await show(tester: tester, state: const OnboardingPermissionsState());
    expect(
      find.byKey(const Key('onboarding_permissions_loading')),
      findsOneWidget,
    );
    await tester.ensureVisible(cta);
    await tester.tap(cta, warnIfMissed: false);
    verifyNever(() => bloc.add(any()));
  });

  testWidgets('every cluster permission has a dock target', (tester) async {
    await show(
      tester: tester,
      state: OnboardingPermissionsState(items: items()),
    );
    for (final permission in order) {
      expect(dock(permission: permission), findsOneWidget);
    }
    expect(
      find.byKey(const Key('onboarding_permission_accessibility')),
      findsNothing,
    );
  });

  testWidgets('the CTA asks for everything that is still off', (tester) async {
    await show(
      tester: tester,
      state: OnboardingPermissionsState(
        items: items(granted: {AppPermission.bluetooth}),
      ),
    );
    expect(
      find.text(
        LocaleKeys.features_onboarding_permissions_cta_allowRemaining.tr(
          namedArgs: {'count': '${order.length - 1}'},
        ),
      ),
      findsOneWidget,
    );
    await tester.ensureVisible(cta);
    await tester.tap(cta);
    verify(() => bloc.add(const OnboardingPermissionsAllRequested())).called(1);
  });

  testWidgets('a pending dock asks for that permission only', (tester) async {
    await show(
      tester: tester,
      state: OnboardingPermissionsState(
        items: items(granted: {AppPermission.bluetooth}),
      ),
    );
    final sms = dock(permission: AppPermission.sms);
    await tester.ensureVisible(sms);
    await tester.tap(sms);
    verify(
      () => bloc.add(
        const OnboardingPermissionRequested(permission: AppPermission.sms),
      ),
    ).called(1);
    final bluetooth = dock(permission: AppPermission.bluetooth);
    await tester.ensureVisible(bluetooth);
    await tester.tap(bluetooth, warnIfMissed: false);
    verifyNever(
      () => bloc.add(
        const OnboardingPermissionRequested(
          permission: AppPermission.bluetooth,
        ),
      ),
    );
  });

  testWidgets('a load failure offers a retry', (tester) async {
    await show(
      tester: tester,
      state: const OnboardingPermissionsState(
        failure: Failure(messageKey: 'unused', serverMessage: 'Broken'),
      ),
    );
    expect(find.text('Broken'), findsOneWidget);
    await tester.ensureVisible(retry);
    await tester.tap(retry);
    verify(() => bloc.add(const OnboardingPermissionsStarted())).called(1);
  });

  testWidgets('a granted cluster continues to pairing', (tester) async {
    await show(
      tester: tester,
      state: OnboardingPermissionsState(items: items()),
    );
    await emit(
      tester: tester,
      state: OnboardingPermissionsState(items: items(granted: order.toSet())),
    );
    await tester.ensureVisible(cta);
    await tester.tap(cta);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(router.current.name, OnboardingPairingRoute.name);
  });

  testWidgets('a partial grant can still continue after asking once', (
    tester,
  ) async {
    await show(
      tester: tester,
      state: OnboardingPermissionsState(
        items: items(granted: {AppPermission.bluetooth}),
        hasRequestedAll: true,
      ),
    );
    expect(
      find.text(
        LocaleKeys.features_onboarding_permissions_cta_continueAnyway.tr(),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the cockpit fits 320 by 568 with double text', (tester) async {
    await show(
      tester: tester,
      state: OnboardingPermissionsState(items: items()),
      scale: 2,
    );
    await tester.ensureVisible(cta);
    await tester.pump();
    await tester.tap(cta);
    verify(() => bloc.add(const OnboardingPermissionsAllRequested())).called(1);
    expect(tester.takeException(), isNull);
  });
}
