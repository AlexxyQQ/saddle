// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:auto_route/auto_route.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:saddle/features/dashboard/presentation/views/widgets/widgets_exports.dart';

import '../../helpers/mock_dashboard_bloc.dart';
import '../../helpers/test_app.dart';

void main() {
  setUpAll(loadTestTranslations);

  DashboardState connected({
    VehicleTelemetry? telemetry,
    VehicleProfile profile = const VehicleProfile(),
    VehicleLinkStatus status = VehicleLinkStatus.connected,
  }) => DashboardState(
    status: status,
    telemetry: telemetry,
    profile: profile,
    now: () => DateTime.utc(2026, 12, 5),
  );

  DashboardState cluster(int km, {int fuelStep = 4}) => connected(
    telemetry: VehicleTelemetry(rangeKm: km, fuelStep: fuelStep),
    profile: const VehicleProfile(ratedKmpl: 500),
  );

  late MockDashboardBloc bloc;
  late ValueNotifier<DashboardState> notifier;
  late RootStackRouter router;

  Future<void> pumpRange(WidgetTester tester, DashboardState state) async {
    bloc = MockDashboardBloc();
    whenListen(bloc, const Stream<DashboardState>.empty(), initialState: state);
    when(() => bloc.isClosed).thenReturn(false);
    notifier = ValueNotifier(state);
    addTearDown(notifier.dispose);
    router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: 'Home',
          path: '/',
          initial: true,
          builder: (_, _) => Scaffold(
            body: SingleChildScrollView(
              child: BlocProvider<DashboardBloc>.value(
                value: bloc,
                child: ValueListenableBuilder<DashboardState>(
                  valueListenable: notifier,
                  builder: (_, value, _) => DashboardRange(state: value),
                ),
              ),
            ),
          ),
        ),
        NamedRouteDef(
          name: VehicleSettingsRoute.name,
          path: '/settings',
          builder: (_, _) => const Text('settings', key: Key('settings_page')),
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pumpAndSettle();
  }

  Future<void> update(WidgetTester tester, DashboardState state) async {
    notifier.value = state;
    await tester.pump(const Duration(milliseconds: 400));
  }

  group('connected with an estimate', () {
    testWidgets('shows the cluster range, a gauge and its source', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pumpRange(tester, cluster(142));
      expect(find.byKey(const Key('dashboard_range')), findsOneWidget);
      expect(find.text('km left'), findsOneWidget);
      expect(find.text('From cluster'), findsOneWidget);
      expect(find.byKey(const Key('dashboard_range_bar')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_range_alert')), findsNothing);
      expect(
        find.bySemanticsLabel('142 kilometres of range left'),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier('dashboard_range'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('labels a profile estimate as estimated', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpRange(
        tester,
        connected(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40),
        ),
      );
      expect(find.text('Estimated · typical mileage'), findsOneWidget);
      expect(
        find.bySemanticsLabel('100 kilometres of range left, estimated'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('names the fill-up and cluster average sources', (
      tester,
    ) async {
      await pumpRange(
        tester,
        connected(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          profile: const VehicleProfile(tankLitres: 5, learnedKmpl: 40),
        ),
      );
      expect(find.text('Estimated · your fill-ups'), findsOneWidget);
      await update(
        tester,
        connected(
          telemetry: const VehicleTelemetry(
            fuelStep: 3,
            averageEconomyKmpl: 40,
          ),
          profile: const VehicleProfile(tankLitres: 5),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Estimated · cluster average'), findsOneWidget);
    });

    testWidgets('hides the gauge when the fuel level is unknown', (
      tester,
    ) async {
      await pumpRange(
        tester,
        connected(telemetry: const VehicleTelemetry(rangeKm: 90)),
      );
      expect(find.byKey(const Key('dashboard_range')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_range_bar')), findsNothing);
    });
  });

  group('low range', () {
    testWidgets('warns at the low threshold', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpRange(tester, cluster(25));
      expect(find.text('Low fuel'), findsOneWidget);
      expect(
        find.bySemanticsLabel('25 kilometres of range left, Low fuel'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('turns critical at ten kilometres', (tester) async {
      await pumpRange(tester, cluster(10));
      expect(find.text('Very low fuel'), findsOneWidget);
      expect(find.text('Low fuel'), findsNothing);
    });

    testWidgets('shows no alert above the threshold', (tester) async {
      await pumpRange(tester, cluster(26));
      expect(find.byKey(const Key('dashboard_range_alert')), findsNothing);
    });
  });

  group('warning haptic', () {
    late List<String> impacts;

    setUp(() {
      impacts = [];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              impacts.add(call.arguments as String);
            }
            return null;
          });
    });

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    int warnings() => impacts
        .where((value) => value == 'HapticFeedbackType.mediumImpact')
        .length;

    testWidgets('fires once when crossing into low', (tester) async {
      await pumpRange(tester, cluster(40));
      expect(warnings(), 0);
      await update(tester, cluster(24));
      await tester.pump(const Duration(milliseconds: 300));
      expect(warnings(), 1);
      await update(tester, cluster(22));
      await update(tester, cluster(9));
      await tester.pump(const Duration(milliseconds: 300));
      expect(warnings(), 1);
    });

    testWidgets('does not fire when already low on first sight', (
      tester,
    ) async {
      await pumpRange(tester, cluster(20));
      await update(tester, cluster(18));
      await tester.pump(const Duration(milliseconds: 300));
      expect(warnings(), 0);
    });

    testWidgets('re-arms after the range recovers past the margin', (
      tester,
    ) async {
      await pumpRange(tester, cluster(40));
      await update(tester, cluster(24));
      await update(tester, cluster(27));
      await update(tester, cluster(24));
      await tester.pump(const Duration(milliseconds: 300));
      expect(warnings(), 1);
      await update(tester, cluster(120));
      await update(tester, cluster(24));
      await tester.pump(const Duration(milliseconds: 300));
      expect(warnings(), 2);
    });
  });

  group('accessibility', () {
    testWidgets('announces only meaningful changes', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpRange(tester, cluster(142));
      final finder = find.bySemanticsIdentifier('dashboard_range');
      expect(
        tester.getSemantics(finder),
        isNot(isSemantics(isLiveRegion: true)),
      );
      await update(tester, cluster(141));
      expect(
        tester.getSemantics(finder),
        isNot(isSemantics(isLiveRegion: true)),
      );
      await update(tester, cluster(130));
      expect(
        tester.getSemantics(finder),
        isSemantics(isLiveRegion: true, label: '130 kilometres of range left'),
      );
      await update(tester, cluster(129));
      expect(
        tester.getSemantics(finder),
        isNot(isSemantics(isLiveRegion: true)),
      );
      await update(tester, cluster(20));
      expect(tester.getSemantics(finder), isSemantics(isLiveRegion: true));
      handle.dispose();
    });
  });

  group('connected without an estimate', () {
    final unusable = connected(
      telemetry: const VehicleTelemetry(fuelStep: 3),
      profile: const VehicleProfile(ratedKmpl: 500),
    );

    testWidgets('prompts to complete the garage profile', (tester) async {
      final handle = tester.ensureSemantics();
      await pumpRange(tester, unusable);
      expect(
        find.text('Add your tank size & mileage in Garage to see range'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('dashboard_range')), findsNothing);
      expect(
        find.bySemanticsIdentifier('dashboard_range_setup'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('opens vehicle settings and refreshes when it returns', (
      tester,
    ) async {
      await pumpRange(tester, unusable);
      await tester.tap(find.byKey(const Key('dashboard_range_setup')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('settings_page')), findsOneWidget);
      await router.maybePop();
      await tester.pumpAndSettle();
      verify(() => bloc.add(const DashboardStarted())).called(1);
    });

    testWidgets('shows nothing while no fuel level has arrived', (
      tester,
    ) async {
      await pumpRange(
        tester,
        connected(telemetry: const VehicleTelemetry(speedKmh: 3)),
      );
      expect(find.byKey(const Key('dashboard_range')), findsNothing);
      expect(find.byKey(const Key('dashboard_range_setup')), findsNothing);
    });

    testWidgets('swaps to the readout once the profile is fixed', (
      tester,
    ) async {
      await pumpRange(tester, unusable);
      await update(
        tester,
        connected(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dashboard_range')), findsOneWidget);
      expect(find.byKey(const Key('dashboard_range_setup')), findsNothing);
    });
  });

  group('disconnected', () {
    for (final link in [
      VehicleLinkStatus.disconnected,
      VehicleLinkStatus.connecting,
    ]) {
      testWidgets('hides the live hero while $link', (tester) async {
        await pumpRange(
          tester,
          connected(
            status: link,
            telemetry: const VehicleTelemetry(rangeKm: 142, fuelStep: 4),
          ),
        );
        expect(find.byKey(const Key('dashboard_range')), findsNothing);
        expect(find.byKey(const Key('dashboard_range_setup')), findsNothing);
      });
    }

    Widget cards(DashboardState state) => MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: SingleChildScrollView(child: DashboardCards(state: state)),
      ),
    );

    testWidgets('shows the last known range muted on the card', (tester) async {
      await tester.pumpWidget(
        cards(
          connected(
            status: VehicleLinkStatus.disconnected,
            telemetry: const VehicleTelemetry(rangeKm: 80),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Est. Range'.toUpperCase()), findsOneWidget);
      expect(find.text('Last known'), findsOneWidget);
      expect(find.text('est.'), findsNothing);
      expect(
        find.ancestor(
          of: find.text('Last known'),
          matching: find.byType(Opacity),
        ),
        findsWidgets,
      );
    });

    testWidgets('marks an estimated last known range', (tester) async {
      await tester.pumpWidget(
        cards(
          connected(
            status: VehicleLinkStatus.disconnected,
            telemetry: const VehicleTelemetry(fuelStep: 3),
            profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('est.'), findsOneWidget);
      expect(find.text('Last known'), findsOneWidget);
    });

    testWidgets('shows a plain card with nothing known', (tester) async {
      await tester.pumpWidget(
        cards(connected(status: VehicleLinkStatus.disconnected)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Est. Range'.toUpperCase()), findsOneWidget);
      expect(find.text('Last known'), findsNothing);
    });

    testWidgets('leaves the range card out while the hero carries it', (
      tester,
    ) async {
      await tester.pumpWidget(cards(cluster(142)));
      await tester.pumpAndSettle();
      expect(find.text('Est. Range'.toUpperCase()), findsNothing);
      expect(find.text('Est. Mileage'.toUpperCase()), findsOneWidget);
    });
  });
}
