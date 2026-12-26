import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/presentation/map/bloc/ride_basemap_cubit.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/entities/guidance_snapshot.dart';
import 'package:saddle/features/navigation/domain/entities/place.dart';
import 'package:saddle/features/navigation/domain/entities/places_book.dart';
import 'package:saddle/features/navigation/domain/enums/guidance_status.dart';
import 'package:saddle/features/navigation/presentation/bloc/navigation_bloc.dart';
import 'package:saddle/features/navigation/presentation/enums/navigation_stage.dart';
import 'package:saddle/features/navigation/presentation/views/screens/navigation_screen.dart';

import '../../../unit/features/navigation/support/test_routes.dart';
import '../../helpers/mock_ride_basemap_cubit.dart';
import '../../helpers/test_app.dart';

class MockNavigationBloc extends MockBloc<NavigationEvent, NavigationState>
    implements NavigationBloc {}

void main() {
  const patan = Place(
    name: 'Patan Durbar Square',
    point: GeoPoint(latitude: 27.01, longitude: 85),
    detail: 'Lalitpur',
  );
  const step = NavStep(
    distanceToTurnM: 240,
    etaSeconds: 600,
    distanceLeftM: 2400,
    maneuver: Maneuver.left,
    instruction: 'Turn left onto Ring Road',
  );
  const book = PlacesBook(disclosed: true, recents: [patan]);

  late MockNavigationBloc bloc;
  late MockRideBasemapCubit basemap;

  setUpAll(() async {
    loadTestTranslations();
    await initializeDateFormatting();
    registerFallbackValue(const NavigationStarted());
  });

  setUp(() {
    bloc = MockNavigationBloc();
    basemap = MockRideBasemapCubit();
    whenListen(
      basemap,
      const Stream<RideBasemapState>.empty(),
      initialState: const RideBasemapState(backup: true),
    );
  });

  Future<void> pump(
    WidgetTester tester,
    NavigationState state, {
    ThemeData? theme,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(
      bloc,
      const Stream<NavigationState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: MultiBlocProvider(
          providers: [
            BlocProvider<NavigationBloc>.value(value: bloc),
            BlocProvider<RideBasemapCubit>.value(value: basemap),
          ],
          child: const NavigationScreen(),
        ),
      ),
    );
    await tester.pump();
  }

  GuidanceSnapshot guidance(
    GuidanceStatus status, {
    NavStep? withStep = step,
  }) => GuidanceSnapshot(
    status: status,
    route: TestRoutes.meridian(),
    destination: patan,
    step: withStep,
    position: const GeoPoint(latitude: 27, longitude: 85),
  );

  group('search stage', () {
    testWidgets('shows a skeleton until the book has loaded', (tester) async {
      await pump(tester, const NavigationState());
      expect(find.byKey(const Key('navigation_loading')), findsOneWidget);
      expect(find.byKey(const Key('navigation_search_field')), findsNothing);
    });

    testWidgets('asks before the first lookup and blocks the field', (
      tester,
    ) async {
      await pump(tester, const NavigationState(loaded: true));
      expect(find.byKey(const Key('navigation_disclosure')), findsOneWidget);
      expect(
        find.textContaining('Places are searched with Photon'),
        findsOneWidget,
      );
      final field = tester.widget<TextField>(
        find.byKey(const Key('navigation_search_field')),
      );
      expect(field.enabled, isFalse);
      await tester.tap(find.byKey(const Key('navigation_disclosure_accept')));
      verify(() => bloc.add(const NavigationDisclosureAccepted())).called(1);
    });

    testWidgets('lists recents and saved places once accepted', (tester) async {
      await pump(tester, const NavigationState(loaded: true, book: book));
      expect(find.byKey(const Key('navigation_disclosure')), findsNothing);
      expect(find.text('Patan Durbar Square'), findsOneWidget);
      expect(find.text('Not set yet'), findsWidgets);
      await tester.tap(find.text('Patan Durbar Square'));
      verify(() => bloc.add(const NavigationPlaceChosen(patan))).called(1);
    });

    testWidgets('choose on map asks for a pin', (tester) async {
      await pump(tester, const NavigationState(loaded: true, book: book));
      await tester.tap(find.byKey(const Key('navigation_choose_on_map')));
      verify(() => bloc.add(const NavigationPinRequested())).called(1);
    });

    testWidgets('asks for more characters before searching', (tester) async {
      await pump(
        tester,
        const NavigationState(loaded: true, book: book, query: 'Pa'),
      );
      expect(find.text('Type at least 3 characters'), findsOneWidget);
    });

    testWidgets('shows the results', (tester) async {
      await pump(
        tester,
        const NavigationState(
          loaded: true,
          book: book,
          query: 'Patan',
          results: [patan],
        ),
      );
      expect(find.byKey(const Key('navigation_results')), findsOneWidget);
    });

    testWidgets('shows a skeleton while searching', (tester) async {
      await pump(
        tester,
        const NavigationState(
          loaded: true,
          book: book,
          query: 'Patan',
          searching: true,
        ),
      );
      expect(
        find.byKey(const Key('navigation_results_loading')),
        findsOneWidget,
      );
    });

    testWidgets('shows an empty state that offers the map', (tester) async {
      await pump(
        tester,
        const NavigationState(loaded: true, book: book, query: 'Zzzzz'),
      );
      expect(find.byKey(const Key('navigation_results_empty')), findsOneWidget);
      expect(find.text('No places found'), findsOneWidget);
    });

    testWidgets('shows an error with a retry', (tester) async {
      await pump(
        tester,
        const NavigationState(
          loaded: true,
          book: book,
          query: 'Patan',
          searchFailure: Failure(messageKey: 'x', type: FailureType.network),
        ),
      );
      expect(find.byKey(const Key('navigation_results_error')), findsOneWidget);
      expect(find.text('Search unavailable'), findsOneWidget);
    });

    testWidgets('credits name the services and OpenStreetMap', (tester) async {
      await pump(tester, const NavigationState(loaded: true, book: book));
      final credits = find.byKey(const Key('navigation_credits'));
      expect(credits, findsOneWidget);
      expect(find.byKey(const Key('navigation_credit_photon')), findsOneWidget);
      expect(
        find.byKey(const Key('navigation_credit_valhalla')),
        findsOneWidget,
      );
    });

    testWidgets('fits a small screen at large text in the dark theme', (
      tester,
    ) async {
      await pump(
        tester,
        const NavigationState(loaded: true),
        theme: AppTheme.dark,
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('map stages', () {
    testWidgets('pick stage explains the long press', (tester) async {
      await pump(
        tester,
        const NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.pick,
        ),
      );
      expect(find.byKey(const Key('navigation_pick_panel')), findsOneWidget);
      expect(find.text('Long-press the map to drop a pin'), findsOneWidget);
    });

    testWidgets('preview shows a loading bar while routing', (tester) async {
      await pump(
        tester,
        const NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.preview,
          destination: patan,
          routing: true,
        ),
      );
      expect(
        find.byKey(const Key('navigation_preview_loading')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('navigation_start')), findsNothing);
    });

    testWidgets('preview says when there is no GPS and retries', (
      tester,
    ) async {
      await pump(
        tester,
        const NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.preview,
          destination: patan,
          noGps: true,
        ),
      );
      expect(find.text('Location unavailable'), findsOneWidget);
      await tester.tap(find.byKey(const Key('navigation_preview_retry')));
      verify(() => bloc.add(const NavigationRouteRetried())).called(1);
    });

    testWidgets('preview shows a route failure', (tester) async {
      await pump(
        tester,
        const NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.preview,
          destination: patan,
          routeFailure: Failure(messageKey: 'x', type: FailureType.network),
        ),
      );
      expect(find.text('No route found'), findsOneWidget);
    });

    testWidgets('preview shows distance and time and starts guidance', (
      tester,
    ) async {
      await pump(
        tester,
        NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.preview,
          destination: patan,
          route: TestRoutes.meridian(),
        ),
      );
      expect(find.text('From your location'), findsOneWidget);
      expect(find.byKey(const Key('navigation_start')), findsOneWidget);
      await tester.tap(find.byKey(const Key('navigation_start')));
      verify(() => bloc.add(const NavigationGuidanceStarted())).called(1);
    });

    for (final (status, text) in [
      (GuidanceStatus.guiding, 'On route'),
      (GuidanceStatus.acquiring, 'Finding your position'),
      (GuidanceStatus.rerouting, 'Finding a new route'),
      (GuidanceStatus.noData, 'No connection. Following the last route.'),
      (GuidanceStatus.gpsLost, 'GPS signal lost'),
    ]) {
      testWidgets('guidance shows ${status.name}', (tester) async {
        await pump(
          tester,
          NavigationState(
            loaded: true,
            book: book,
            stage: NavigationStage.guiding,
            destination: patan,
            route: TestRoutes.meridian(),
            guidance: guidance(status),
          ),
        );
        expect(find.text(text), findsOneWidget);
        expect(find.byKey(const Key('navigation_banner')), findsOneWidget);
        expect(find.text('Turn left onto Ring Road'), findsOneWidget);
        expect(find.text('To Patan Durbar Square'), findsOneWidget);
      });
    }

    testWidgets('stop sends the stop event', (tester) async {
      await pump(
        tester,
        NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.guiding,
          destination: patan,
          route: TestRoutes.meridian(),
          guidance: guidance(GuidanceStatus.guiding),
        ),
      );
      await tester.tap(find.byKey(const Key('navigation_stop')));
      verify(() => bloc.add(const NavigationGuidanceStopped())).called(1);
    });

    testWidgets('arrival offers done instead of stop', (tester) async {
      await pump(
        tester,
        NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.guiding,
          destination: patan,
          route: TestRoutes.meridian(),
          guidance: guidance(GuidanceStatus.arrived, withStep: null),
        ),
      );
      expect(find.text('You have arrived'), findsOneWidget);
      expect(find.text('Done'), findsOneWidget);
      expect(find.byKey(const Key('navigation_banner')), findsNothing);
    });

    testWidgets('guidance fits a small screen at large text', (tester) async {
      await pump(
        tester,
        NavigationState(
          loaded: true,
          book: book,
          stage: NavigationStage.guiding,
          destination: patan,
          route: TestRoutes.meridian(),
          guidance: guidance(GuidanceStatus.noData),
        ),
        theme: AppTheme.dark,
        size: const Size(320, 568),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('navigation_stop')), findsOneWidget);
    });
  });
}
