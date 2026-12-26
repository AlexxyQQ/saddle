import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/entities/guidance_snapshot.dart';
import 'package:saddle/features/navigation/domain/entities/place.dart';
import 'package:saddle/features/navigation/domain/entities/places_book.dart';
import 'package:saddle/features/navigation/domain/enums/guidance_status.dart';
import 'package:saddle/features/navigation/domain/enums/saved_place_kind.dart';
import 'package:saddle/features/navigation/domain/params/plan_route_params.dart';
import 'package:saddle/features/navigation/domain/params/search_places_params.dart';
import 'package:saddle/features/navigation/domain/params/set_saved_place_params.dart';
import 'package:saddle/features/navigation/domain/params/start_guidance_params.dart';
import 'package:saddle/features/navigation/domain/usecases/acknowledge_disclosure_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/forget_place_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/get_current_position_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/get_places_book_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/plan_route_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/remember_place_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/search_places_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/set_saved_place_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/start_guidance_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/stop_guidance_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/watch_guidance_use_case.dart';
import 'package:saddle/features/navigation/presentation/bloc/navigation_bloc.dart';
import 'package:saddle/features/navigation/presentation/enums/navigation_stage.dart';

import '../../support/test_routes.dart';

class _GetBook extends Mock implements GetPlacesBookUseCase {}

class _Search extends Mock implements SearchPlacesUseCase {}

class _Plan extends Mock implements PlanRouteUseCase {}

class _Position extends Mock implements GetCurrentPositionUseCase {}

class _Start extends Mock implements StartGuidanceUseCase {}

class _Stop extends Mock implements StopGuidanceUseCase {}

class _Watch extends Mock implements WatchGuidanceUseCase {}

class _Remember extends Mock implements RememberPlaceUseCase {}

class _Forget extends Mock implements ForgetPlaceUseCase {}

class _SetSaved extends Mock implements SetSavedPlaceUseCase {}

class _Acknowledge extends Mock implements AcknowledgeDisclosureUseCase {}

void main() {
  const failure = Failure(messageKey: 'error.key', type: FailureType.network);
  const here = GeoPoint(latitude: 27, longitude: 85);
  const patan = Place(
    name: 'Patan',
    point: GeoPoint(latitude: 27.01, longitude: 85),
  );
  const disclosed = PlacesBook(disclosed: true);
  final route = TestRoutes.meridian();

  late _GetBook getBook;
  late _Search search;
  late _Plan plan;
  late _Position position;
  late _Start start;
  late _Stop stop;
  late _Watch watch;
  late _Remember remember;
  late _Forget forget;
  late _SetSaved setSaved;
  late _Acknowledge acknowledge;
  late StreamController<GuidanceSnapshot> snapshots;

  setUpAll(() {
    registerFallbackValue(
      const SearchPlacesParams(query: '', languageCode: 'en'),
    );
    registerFallbackValue(const PlanRouteParams(from: here, to: here));
    registerFallbackValue(const SetSavedPlaceParams(kind: SavedPlaceKind.home));
    registerFallbackValue(
      StartGuidanceParams(route: TestRoutes.meridian(), destination: patan),
    );
    registerFallbackValue(patan);
  });

  setUp(() {
    getBook = _GetBook();
    search = _Search();
    plan = _Plan();
    position = _Position();
    start = _Start();
    stop = _Stop();
    watch = _Watch();
    remember = _Remember();
    forget = _Forget();
    setSaved = _SetSaved();
    acknowledge = _Acknowledge();
    snapshots = StreamController<GuidanceSnapshot>.broadcast();
    when(() => getBook()).thenAnswer((_) async => right(disclosed));
    when(() => watch()).thenAnswer((_) => snapshots.stream);
    when(() => position()).thenAnswer((_) async => here);
    when(() => start(params: any(named: 'params'))).thenAnswer((_) async {});
    when(() => stop()).thenAnswer((_) async {});
  });

  tearDown(() => snapshots.close());

  NavigationBloc build() => NavigationBloc(
    getBook: getBook,
    searchPlaces: search,
    planRoute: plan,
    getCurrentPosition: position,
    startGuidance: start,
    stopGuidance: stop,
    watchGuidance: watch,
    rememberPlace: remember,
    forgetPlace: forget,
    setSavedPlace: setSaved,
    acknowledgeDisclosure: acknowledge,
    debounce: Duration.zero,
  );

  blocTest<NavigationBloc, NavigationState>(
    'started loads the book',
    build: build,
    act: (bloc) => bloc.add(const NavigationStarted()),
    verify: (bloc) {
      expect(bloc.state.loaded, isTrue);
      expect(bloc.state.book, disclosed);
      expect(bloc.state.canSearch, isTrue);
    },
  );

  blocTest<NavigationBloc, NavigationState>(
    'started keeps going when the book cannot be read',
    build: () {
      when(() => getBook()).thenAnswer((_) async => left(failure));
      return build();
    },
    act: (bloc) => bloc.add(const NavigationStarted()),
    verify: (bloc) {
      expect(bloc.state.loaded, isTrue);
      expect(bloc.state.searchFailure, failure);
      expect(bloc.state.canSearch, isFalse);
    },
  );

  group('search', () {
    blocTest<NavigationBloc, NavigationState>(
      'a short query makes no request',
      build: build,
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const NavigationQueryChanged(query: 'Pa ', languageCode: 'en'),
        );
      },
      verify: (bloc) {
        verifyNever(() => search(params: any(named: 'params')));
        expect(bloc.state.hasQuery, isFalse);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'nothing is sent before the disclosure is accepted',
      build: () {
        when(
          () => getBook(),
        ).thenAnswer((_) async => right(const PlacesBook()));
        return build();
      },
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const NavigationQueryChanged(query: 'Patan', languageCode: 'en'),
        );
      },
      verify: (_) => verifyNever(() => search(params: any(named: 'params'))),
    );

    blocTest<NavigationBloc, NavigationState>(
      'a query returns trimmed results',
      build: () {
        when(
          () => search(params: any(named: 'params')),
        ).thenAnswer((_) async => right(const [patan]));
        return build();
      },
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const NavigationQueryChanged(query: ' Patan ', languageCode: 'en'),
        );
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) {
        expect(bloc.state.results, [patan]);
        expect(bloc.state.searching, isFalse);
        verify(
          () => search(
            params: const SearchPlacesParams(
              query: 'Patan',
              languageCode: 'en',
            ),
          ),
        ).called(1);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'only the last of quick keystrokes is sent',
      build: () {
        when(
          () => search(params: any(named: 'params')),
        ).thenAnswer((_) async => right(const [patan]));
        return NavigationBloc(
          getBook: getBook,
          searchPlaces: search,
          planRoute: plan,
          getCurrentPosition: position,
          startGuidance: start,
          stopGuidance: stop,
          watchGuidance: watch,
          rememberPlace: remember,
          forgetPlace: forget,
          setSavedPlace: setSaved,
          acknowledgeDisclosure: acknowledge,
          debounce: const Duration(milliseconds: 50),
        );
      },
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        bloc
          ..add(const NavigationQueryChanged(query: 'Pat', languageCode: 'en'))
          ..add(const NavigationQueryChanged(query: 'Pata', languageCode: 'en'))
          ..add(
            const NavigationQueryChanged(query: 'Patan', languageCode: 'en'),
          );
      },
      wait: const Duration(milliseconds: 200),
      verify: (_) {
        verify(() => search(params: any(named: 'params'))).called(1);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'a failure is kept for the screen',
      build: () {
        when(
          () => search(params: any(named: 'params')),
        ).thenAnswer((_) async => left(failure));
        return build();
      },
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(
          const NavigationQueryChanged(query: 'Patan', languageCode: 'en'),
        );
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) {
        expect(bloc.state.searchFailure, failure);
        expect(bloc.state.searching, isFalse);
      },
    );
  });

  group('disclosure', () {
    blocTest<NavigationBloc, NavigationState>(
      'accepting opens search',
      build: () {
        when(
          () => getBook(),
        ).thenAnswer((_) async => right(const PlacesBook()));
        when(() => acknowledge()).thenAnswer((_) async => right(disclosed));
        return build();
      },
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        bloc.add(const NavigationDisclosureAccepted());
      },
      verify: (bloc) => expect(bloc.state.canSearch, isTrue),
    );
  });

  group('route preview', () {
    blocTest<NavigationBloc, NavigationState>(
      'choosing a place plans a route from here',
      build: () {
        when(
          () => plan(params: any(named: 'params')),
        ).thenAnswer((_) async => right(route));
        return build();
      },
      act: (bloc) => bloc.add(const NavigationPlaceChosen(patan)),
      verify: (bloc) {
        expect(bloc.state.stage, NavigationStage.preview);
        expect(bloc.state.route, route);
        expect(bloc.state.here, here);
        expect(bloc.state.previewReady, isTrue);
        verify(
          () => plan(
            params: PlanRouteParams(from: here, to: patan.point),
          ),
        ).called(1);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'no position means no request',
      build: () {
        when(() => position()).thenAnswer((_) async => null);
        return build();
      },
      act: (bloc) => bloc.add(const NavigationPlaceChosen(patan)),
      verify: (bloc) {
        expect(bloc.state.noGps, isTrue);
        expect(bloc.state.routing, isFalse);
        verifyNever(() => plan(params: any(named: 'params')));
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'a failed route can be retried',
      build: () {
        var calls = 0;
        when(
          () => plan(params: any(named: 'params')),
        ).thenAnswer((_) async => ++calls == 1 ? left(failure) : right(route));
        return build();
      },
      act: (bloc) async {
        bloc.add(const NavigationPlaceChosen(patan));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(bloc.state.routeFailure, failure);
        bloc.add(const NavigationRouteRetried());
      },
      wait: const Duration(milliseconds: 50),
      verify: (bloc) {
        expect(bloc.state.route, route);
        expect(bloc.state.routeFailure, isNull);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'going back to search clears the preview',
      build: () {
        when(
          () => plan(params: any(named: 'params')),
        ).thenAnswer((_) async => right(route));
        return build();
      },
      act: (bloc) async {
        bloc.add(const NavigationPlaceChosen(patan));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(const NavigationSearchRequested());
      },
      verify: (bloc) {
        expect(bloc.state.stage, NavigationStage.search);
        expect(bloc.state.route, isNull);
        expect(bloc.state.destination, isNull);
      },
    );
  });

  group('map pick', () {
    blocTest<NavigationBloc, NavigationState>(
      'a pin request centres on the current position',
      build: build,
      act: (bloc) => bloc.add(const NavigationPinRequested()),
      verify: (bloc) {
        expect(bloc.state.stage, NavigationStage.pick);
        expect(bloc.state.here, here);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'a dropped pin becomes an unnamed place',
      build: build,
      act: (bloc) => bloc.add(NavigationPinDropped(patan.point)),
      verify: (bloc) {
        expect(bloc.state.picked?.pinned, isTrue);
        expect(bloc.state.picked?.point, patan.point);
        expect(bloc.state.picked?.detail, '27.01000, 85.00000');
      },
    );
  });

  group('guidance', () {
    blocTest<NavigationBloc, NavigationState>(
      'starting hands the route over and remembers the place',
      build: () {
        when(
          () => plan(params: any(named: 'params')),
        ).thenAnswer((_) async => right(route));
        when(() => remember(place: any(named: 'place'))).thenAnswer(
          (_) async =>
              right(const PlacesBook(recents: [patan], disclosed: true)),
        );
        return build();
      },
      act: (bloc) async {
        bloc.add(const NavigationPlaceChosen(patan));
        await Future<void>.delayed(const Duration(milliseconds: 20));
        bloc.add(const NavigationGuidanceStarted());
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) {
        verify(() => start(params: any(named: 'params'))).called(1);
        verify(() => remember(place: patan)).called(1);
        expect(bloc.state.book.recents, [patan]);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'starting without a route does nothing',
      build: build,
      act: (bloc) => bloc.add(const NavigationGuidanceStarted()),
      verify: (_) => verifyNever(() => start(params: any(named: 'params'))),
    );

    blocTest<NavigationBloc, NavigationState>(
      'active guidance moves the screen to the guiding stage and back',
      build: build,
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        snapshots.add(
          GuidanceSnapshot(
            status: GuidanceStatus.guiding,
            route: route,
            destination: patan,
          ),
        );
        await Future<void>.delayed(Duration.zero);
        expect(bloc.state.stage, NavigationStage.guiding);
        expect(bloc.state.destination, patan);
        snapshots.add(const GuidanceSnapshot());
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) {
        expect(bloc.state.stage, NavigationStage.search);
        expect(bloc.state.route, isNull);
        expect(bloc.state.destination, isNull);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'arrival stays on the guiding stage',
      build: build,
      act: (bloc) async {
        bloc.add(const NavigationStarted());
        await Future<void>.delayed(Duration.zero);
        snapshots.add(
          GuidanceSnapshot(
            status: GuidanceStatus.arrived,
            route: route,
            destination: patan,
          ),
        );
      },
      wait: const Duration(milliseconds: 20),
      verify: (bloc) => expect(bloc.state.stage, NavigationStage.guiding),
    );

    blocTest<NavigationBloc, NavigationState>(
      'stopping calls the use case',
      build: build,
      act: (bloc) => bloc.add(const NavigationGuidanceStopped()),
      verify: (_) => verify(() => stop()).called(1),
    );
  });

  group('places', () {
    blocTest<NavigationBloc, NavigationState>(
      'forgetting updates the book',
      build: () {
        when(
          () => forget(place: any(named: 'place')),
        ).thenAnswer((_) async => right(disclosed));
        return build();
      },
      act: (bloc) => bloc.add(const NavigationPlaceForgotten(patan)),
      verify: (bloc) {
        expect(bloc.state.book, disclosed);
        verify(() => forget(place: patan)).called(1);
      },
    );

    blocTest<NavigationBloc, NavigationState>(
      'saving home updates the book',
      build: () {
        when(() => setSaved(params: any(named: 'params'))).thenAnswer(
          (_) async => right(const PlacesBook(home: patan, disclosed: true)),
        );
        return build();
      },
      act: (bloc) => bloc.add(
        const NavigationSavedChanged(kind: SavedPlaceKind.home, place: patan),
      ),
      verify: (bloc) {
        expect(bloc.state.book.home, patan);
        expect(bloc.state.mapCenter, patan.point);
      },
    );
  });
}
