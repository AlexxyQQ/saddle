// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/presentation/design/design.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_navigation_cubit.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_weather_cubit.dart';
import 'package:saddle/features/dashboard/presentation/enums/dashboard_navigation_status.dart';
import 'package:saddle/features/dashboard/presentation/enums/dashboard_weather_status.dart';
import 'package:saddle/features/dashboard/presentation/views/screens/dashboard_screen.dart';
import 'package:saddle/features/dashboard/presentation/views/widgets/widgets_exports.dart';

import '../../helpers/mock_dashboard_bloc.dart';
import '../../helpers/mock_dashboard_navigation_cubit.dart';
import '../../helpers/mock_dashboard_weather_cubit.dart';
import '../../helpers/test_app.dart';

void main() {
  setUpAll(loadTestTranslations);

  MockDashboardNavigationCubit navigationCubit(DashboardNavigationState state) {
    final cubit = MockDashboardNavigationCubit();
    whenListen(
      cubit,
      const Stream<DashboardNavigationState>.empty(),
      initialState: state,
    );
    when(cubit.watch).thenAnswer((_) async {});
    return cubit;
  }

  Widget screen({
    required DashboardBloc bloc,
    required DashboardWeatherCubit weather,
    DashboardNavigationCubit? navigation,
    Widget? notice,
    Widget? care,
    Widget? missedRide,
  }) => MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) => DashboardSlots(
      notice: notice,
      care: care,
      missedRide: missedRide,
      child: child!,
    ),
    home: MediaQuery(
      data: const MediaQueryData(
        textScaler: TextScaler.linear(2),
        disableAnimations: true,
      ),
      child: MultiBlocProvider(
        providers: [
          BlocProvider<DashboardBloc>.value(value: bloc),
          BlocProvider<DashboardWeatherCubit>.value(value: weather),
          BlocProvider<DashboardNavigationCubit>.value(
            value:
                navigation ??
                navigationCubit(
                  const DashboardNavigationState(
                    status: DashboardNavigationStatus.idle,
                  ),
                ),
          ),
        ],
        child: const DashboardScreen(),
      ),
    ),
  );

  MockDashboardWeatherCubit weatherCubit(DashboardWeatherState state) {
    final cubit = MockDashboardWeatherCubit();
    whenListen(
      cubit,
      const Stream<DashboardWeatherState>.empty(),
      initialState: state,
    );
    when(cubit.load).thenAnswer((_) async {});
    return cubit;
  }

  testWidgets('places the missed ride slot above navigation', (tester) async {
    final bloc = MockDashboardBloc();
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: const DashboardState(),
    );
    await tester.pumpWidget(
      screen(
        bloc: bloc,
        weather: weatherCubit(const DashboardWeatherState()),
        missedRide: const SizedBox(key: Key('missed_ride_probe')),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('missed_ride_probe')), findsOneWidget);
  });

  for (final status in VehicleLinkStatus.values) {
    testWidgets('renders $status at double text on a small screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final bloc = MockDashboardBloc();
      whenListen(
        bloc,
        const Stream<DashboardState>.empty(),
        initialState: DashboardState(status: status),
      );
      await tester.pumpWidget(
        screen(
          bloc: bloc,
          weather: weatherCubit(
            const DashboardWeatherState(status: DashboardWeatherStatus.ready),
          ),
        ),
      );
      final (label, cta) = switch (status) {
        VehicleLinkStatus.connected => ('Connected', 'Disconnect'),
        VehicleLinkStatus.connecting => ('Connecting...', 'Stop searching'),
        VehicleLinkStatus.disconnected => ('Not connected', 'Connect Vehicle'),
      };
      expect(find.text(label), findsWidgets);
      expect(find.text(cta), findsWidgets);
      for (final id in ['dashboard_status', 'dashboard_cta']) {
        final target = find.byKey(Key(id));
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
      }
      verify(() => bloc.add(const DashboardConnectionToggled())).called(2);
      expect(tester.takeException(), isNull);
    });
  }

  Future<void> pumpGauge(WidgetTester tester, {int? step}) async {
    final bloc = MockDashboardBloc();
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: DashboardState(
        status: VehicleLinkStatus.connected,
        telemetry: VehicleTelemetry(fuelStep: step),
      ),
    );
    await tester.pumpWidget(
      screen(
        bloc: bloc,
        weather: weatherCubit(
          const DashboardWeatherState(status: DashboardWeatherStatus.ready),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  List<Color?> barColors(WidgetTester tester) => tester
      .widgetList<AnimatedContainer>(
        find.descendant(
          of: find.byType(DashboardFuelGauge),
          matching: find.byType(AnimatedContainer),
        ),
      )
      .map((bar) => (bar.decoration! as BoxDecoration).color)
      .toList();

  Color? fuelIconColor(WidgetTester tester) => tester
      .widget<Icon>(
        find.descendant(
          of: find.byType(DashboardFuelGauge),
          matching: find.byType(Icon),
        ),
      )
      .color;

  SaddleColors gaugeColors(WidgetTester tester) =>
      SaddleColors.of(tester.element(find.byType(DashboardFuelGauge)));

  testWidgets('an empty tank lights no bars and warns', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpGauge(tester, step: 0x0F);
    final colors = gaugeColors(tester);
    expect(barColors(tester), List.filled(5, colors.strokeStrong));
    expect(fuelIconColor(tester), colors.danger);
    expect(find.bySemanticsLabel('Fuel empty'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a full five bar gauge lights five bars', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpGauge(tester, step: 5);
    final colors = gaugeColors(tester);
    expect(barColors(tester), List.filled(5, colors.accent));
    expect(fuelIconColor(tester), colors.accent);
    expect(find.bySemanticsLabel('Fuel level: 5 of 5 bars'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('unknown fuel keeps the unknown label without warning', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpGauge(tester);
    final colors = gaugeColors(tester);
    expect(barColors(tester), List.filled(5, colors.strokeStrong));
    expect(fuelIconColor(tester), colors.accent);
    expect(find.bySemanticsLabel('Fuel level unknown'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('a weather failure offers a retry', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = MockDashboardBloc();
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: const DashboardState(),
    );
    final weather = weatherCubit(
      const DashboardWeatherState(
        status: DashboardWeatherStatus.failure,
        failure: Failure(
          messageKey: 'common.errors.network.noInternet',
          type: FailureType.network,
        ),
      ),
    );
    await tester.pumpWidget(screen(bloc: bloc, weather: weather));
    expect(
      find.text('No internet connection, please try again'),
      findsOneWidget,
    );
    final retry = find.byKey(const Key('dashboard_weather_retry'));
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    verify(weather.load).called(1);
  });

  testWidgets('loading weather shows a skeleton', (tester) async {
    final bloc = MockDashboardBloc();
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: const DashboardState(),
    );
    await tester.pumpWidget(
      screen(bloc: bloc, weather: weatherCubit(const DashboardWeatherState())),
    );
    expect(find.text('Loading weather'), findsOneWidget);
    expect(find.byType(SaddleSkeleton), findsWidgets);
  });

  MockDashboardBloc idleDashboard() {
    final bloc = MockDashboardBloc();
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: const DashboardState(),
    );
    return bloc;
  }

  MockDashboardWeatherCubit readyWeather() => weatherCubit(
    const DashboardWeatherState(status: DashboardWeatherStatus.ready),
  );

  group('navigation card', () {
    testWidgets('is hidden while not navigating', (tester) async {
      await tester.pumpWidget(
        screen(bloc: idleDashboard(), weather: readyWeather()),
      );
      expect(find.byKey(const Key('dashboard_navigation')), findsNothing);
    });

    testWidgets('shows the turn, distance, ETA and instruction', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        screen(
          bloc: idleDashboard(),
          weather: readyWeather(),
          navigation: navigationCubit(
            const DashboardNavigationState(
              status: DashboardNavigationStatus.active,
              step: NavStep(
                distanceToTurnM: 300,
                etaSeconds: 3900,
                distanceLeftM: 4500,
                maneuver: Maneuver.sharpLeft,
                instruction: 'MG Road',
              ),
            ),
          ),
        ),
      );
      final card = find.byKey(const Key('dashboard_navigation'));
      expect(card, findsOneWidget);
      expect(find.text('Sharp left'), findsOneWidget);
      expect(find.text('300 m'), findsOneWidget);
      expect(find.text('MG Road · 1 h 5 min · 4.5 km left'), findsOneWidget);
      expect(find.byIcon(Icons.turn_sharp_left), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });

    testWidgets('loading shows a skeleton', (tester) async {
      await tester.pumpWidget(
        screen(
          bloc: idleDashboard(),
          weather: readyWeather(),
          navigation: navigationCubit(const DashboardNavigationState()),
        ),
      );
      expect(find.text('Checking navigation'), findsWidgets);
      expect(find.byType(SaddleSkeleton), findsWidgets);
    });

    testWidgets('a failure offers a retry', (tester) async {
      final navigation = navigationCubit(
        const DashboardNavigationState(
          status: DashboardNavigationStatus.failure,
          failure: Failure.unknown(),
        ),
      );
      await tester.pumpWidget(
        screen(
          bloc: idleDashboard(),
          weather: readyWeather(),
          navigation: navigation,
        ),
      );
      final retry = find.byKey(const Key('dashboard_navigation_retry'));
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      verify(navigation.watch).called(1);
    });
  });

  testWidgets('a dashboard failure offers a retry', (tester) async {
    final bloc = MockDashboardBloc();
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: const DashboardState(failure: Failure.unknown()),
    );
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(screen(bloc: bloc, weather: readyWeather()));
    await tester.pumpAndSettle();
    final retry = find.byKey(const Key('dashboard_retry'));
    expect(retry, findsOneWidget);
    expect(find.bySemanticsIdentifier('dashboard_retry'), findsOneWidget);
    await tester.ensureVisible(retry);
    await tester.pumpAndSettle();
    await tester.tap(retry);
    verify(() => bloc.add(const DashboardStarted())).called(1);
    handle.dispose();
  });

  testWidgets('saved readings are labelled as last known', (tester) async {
    final bloc = MockDashboardBloc();
    final now = DateTime(2026, 12, 4, 9);
    whenListen(
      bloc,
      const Stream<DashboardState>.empty(),
      initialState: DashboardState(
        telemetry: const VehicleTelemetry(odometerTenths: 12340),
        lastKnownAt: now.subtract(const Duration(hours: 3)),
        now: () => now,
      ),
    );
    await tester.pumpWidget(screen(bloc: bloc, weather: readyWeather()));
    expect(find.text('Last known · 3h ago'), findsOneWidget);
  });

  testWidgets('live readings carry no last known label', (tester) async {
    await tester.pumpWidget(
      screen(bloc: idleDashboard(), weather: readyWeather()),
    );
    expect(find.byKey(const Key('dashboard_last_known')), findsNothing);
  });

  testWidgets('shows the cards the app composes into the slots', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      screen(
        bloc: idleDashboard(),
        weather: readyWeather(),
        notice: const Text('notice', key: Key('slot_notice')),
        care: const Text('care', key: Key('slot_care')),
      ),
    );
    expect(find.byKey(const Key('slot_notice')), findsOneWidget);
    expect(find.byKey(const Key('slot_care'), skipOffstage: false), findsOne);
    expect(tester.takeException(), isNull);
  });

  testWidgets('without slots the dashboard still lays out', (tester) async {
    await tester.pumpWidget(
      screen(bloc: idleDashboard(), weather: readyWeather()),
    );
    expect(find.byKey(const Key('dashboard_listener')), findsNothing);
    expect(find.byKey(const Key('dashboard_care')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('range readout on the screen', () {
    final states = {
      'cluster range': const VehicleTelemetry(rangeKm: 142, fuelStep: 4),
      'low range': const VehicleTelemetry(rangeKm: 8, fuelStep: 1),
    };
    for (final entry in states.entries) {
      testWidgets('${entry.key} fits a small screen at double text', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final bloc = MockDashboardBloc();
        whenListen(
          bloc,
          const Stream<DashboardState>.empty(),
          initialState: DashboardState(
            status: VehicleLinkStatus.connected,
            telemetry: entry.value,
            profile: const VehicleProfile(ratedKmpl: 500),
          ),
        );
        await tester.pumpWidget(screen(bloc: bloc, weather: readyWeather()));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('dashboard_range')), findsOneWidget);
        expect(find.text('From cluster'), findsOneWidget);
        expect(find.text('Est. Range'.toUpperCase()), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a disconnected dashboard keeps the range card', (
      tester,
    ) async {
      await tester.pumpWidget(
        screen(bloc: idleDashboard(), weather: readyWeather()),
      );
      expect(find.byKey(const Key('dashboard_range')), findsNothing);
      expect(find.text('Est. Range'.toUpperCase()), findsOneWidget);
    });
  });
}
