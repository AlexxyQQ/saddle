import 'dart:async';

import 'package:auto_route/auto_route.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/config/constants/gen/locale_keys.g.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/onboarding/domain/entities/vehicle.dart';
import 'package:saddle/features/onboarding/domain/enums/pairing_status.dart';
import 'package:saddle/features/onboarding/presentation/bloc/pairing/onboarding_pairing_bloc.dart';
import 'package:saddle/features/onboarding/presentation/enums/pairing_status_content.dart';
import 'package:saddle/features/onboarding/presentation/views/screens/onboarding_pairing_screen.dart';

import '../../../helpers/test_app.dart';

class MockPairingBloc
    extends MockBloc<OnboardingPairingEvent, OnboardingPairingState>
    implements OnboardingPairingBloc {}

void main() {
  const vehicle = Vehicle(id: 'AA:BB:CC:DD:EE:FF', name: 'TVSBT01', rssi: -64);
  const ready = OnboardingPairingState(
    status: PairingStatus.ready,
    vehicle: vehicle,
  );
  const error = Failure(
    messageKey: 'unused',
    serverMessage: 'Please try once more.',
  );
  late MockPairingBloc bloc;
  late StreamController<OnboardingPairingState> updates;
  final cta = find.byKey(const Key('onboarding_pairing_cta'));
  final blip = find.byKey(const Key('onboarding_pairing_blip'));
  final retry = find.byKey(const Key('onboarding_pairing_retry'));
  final skip = find.byKey(const Key('onboarding_pairing_skip'));

  setUpAll(loadTestTranslations);
  setUp(() {
    bloc = MockPairingBloc();
    updates = StreamController<OnboardingPairingState>();
    whenListen(
      bloc,
      updates.stream,
      initialState: const OnboardingPairingState(),
    );
  });
  tearDown(() => updates.close());

  Widget screen({required double scale}) => Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(disableAnimations: true, textScaler: TextScaler.linear(scale)),
      child: BlocProvider<OnboardingPairingBloc>.value(
        value: bloc,
        child: const OnboardingPairingScreen(),
      ),
    ),
  );

  Future<void> show({required WidgetTester tester, double scale = 1}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: screen(scale: scale),
      ),
    );
  }

  Future<void> emit({
    required WidgetTester tester,
    required OnboardingPairingState state,
  }) async {
    updates.add(state);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a found cluster can be connected from the blip or the CTA', (
    tester,
  ) async {
    await show(tester: tester);
    expect(blip, findsNothing);
    expect(find.text(PairingStatus.scanning.title), findsOneWidget);
    await emit(tester: tester, state: ready);
    expect(find.text('TVSBT01'), findsOneWidget);
    expect(tester.getSemantics(blip).identifier, 'onboarding_pairing_blip');
    await tester.tap(blip);
    await tester.tap(cta);
    verify(() => bloc.add(const PairingConnectRequested())).called(2);
  });

  testWidgets('pairing blocks back, skip and repeat connection requests', (
    tester,
  ) async {
    await show(tester: tester);
    await emit(
      tester: tester,
      state: ready.copyWith(status: PairingStatus.pairing),
    );
    expect(
      tester.widget<PopScope<Object?>>(find.byType(PopScope<Object?>)).canPop,
      isFalse,
    );
    await tester.tap(cta, warnIfMissed: false);
    await tester.tap(blip, warnIfMissed: false);
    await tester.tap(skip, warnIfMissed: false);
    verifyNever(() => bloc.add(const PairingConnectRequested()));
    verifyNever(() => bloc.add(const PairingSkipped()));
  });

  testWidgets('a Bluetooth failure shows its message and retries the scan', (
    tester,
  ) async {
    await show(tester: tester);
    await emit(
      tester: tester,
      state: ready.copyWith(
        status: PairingStatus.failure,
        failure: () => error,
      ),
    );
    expect(find.text(error.serverMessage!), findsOneWidget);
    await tester.tap(retry);
    verify(() => bloc.add(const PairingRetried())).called(1);
  });

  testWidgets('a rider without a vehicle nearby can pair later', (
    tester,
  ) async {
    await show(tester: tester);
    await emit(
      tester: tester,
      state: const OnboardingPairingState(status: PairingStatus.failure),
    );
    await tester.tap(skip);
    verify(() => bloc.add(const PairingSkipped())).called(1);
  });

  testWidgets('a connected vehicle finishes onboarding once', (tester) async {
    await show(tester: tester);
    await emit(
      tester: tester,
      state: ready.copyWith(status: PairingStatus.connected),
    );
    await tester.tap(cta);
    verify(() => bloc.add(const PairingFinished())).called(1);
    await emit(
      tester: tester,
      state: ready.copyWith(
        status: PairingStatus.connected,
        isCompleting: true,
      ),
    );
    expect(
      find.text(LocaleKeys.features_onboarding_pairing_cta_completing.tr()),
      findsOneWidget,
    );
    await tester.tap(cta, warnIfMissed: false);
    verifyNever(() => bloc.add(const PairingFinished()));
  });

  testWidgets(
    'CTA stays reachable at 320 by 568 with double text and reduced motion',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await show(tester: tester, scale: 2);
      await emit(tester: tester, state: ready);
      await tester.ensureVisible(cta);
      await tester.pump();
      await tester.tap(cta);
      verify(() => bloc.add(const PairingConnectRequested())).called(1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('completion replaces onboarding with the dashboard', (
    tester,
  ) async {
    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: OnboardingPairingRoute.name,
          path: '/',
          builder: (_, _) => screen(scale: 1),
        ),
        NamedRouteDef(
          name: DashboardRoute.name,
          path: '/dashboard',
          builder: (_, _) => const SizedBox(),
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pump();
    final connected = ready.copyWith(status: PairingStatus.connected);
    await emit(tester: tester, state: connected);
    expect(router.current.name, OnboardingPairingRoute.name);
    await emit(tester: tester, state: connected.copyWith(isCompleted: true));
    await tester.pump(const Duration(seconds: 1));
    expect(router.stack.map((page) => page.name), [DashboardRoute.name]);
  });
}
