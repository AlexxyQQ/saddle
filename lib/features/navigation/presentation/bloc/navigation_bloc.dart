import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/services/logger/data/app_logger.dart';

import '../../domain/entities/guidance_snapshot.dart';
import '../../domain/entities/place.dart';
import '../../domain/enums/guidance_status.dart';
import '../../domain/params/plan_route_params.dart';
import '../../domain/params/search_places_params.dart';
import '../../domain/params/set_saved_place_params.dart';
import '../../domain/params/start_guidance_params.dart';
import '../../domain/usecases/acknowledge_disclosure_use_case.dart';
import '../../domain/usecases/forget_place_use_case.dart';
import '../../domain/usecases/get_current_position_use_case.dart';
import '../../domain/usecases/get_places_book_use_case.dart';
import '../../domain/usecases/plan_route_use_case.dart';
import '../../domain/usecases/remember_place_use_case.dart';
import '../../domain/usecases/search_places_use_case.dart';
import '../../domain/usecases/set_saved_place_use_case.dart';
import '../../domain/usecases/start_guidance_use_case.dart';
import '../../domain/usecases/stop_guidance_use_case.dart';
import '../../domain/usecases/watch_guidance_use_case.dart';
import '../enums/navigation_stage.dart';
import 'navigation_event.dart';
import 'navigation_state.dart';

export 'navigation_event.dart';
export 'navigation_state.dart';

@injectable
class NavigationBloc extends Bloc<NavigationEvent, NavigationState> {
  NavigationBloc({
    required GetPlacesBookUseCase getBook,
    required SearchPlacesUseCase searchPlaces,
    required PlanRouteUseCase planRoute,
    required GetCurrentPositionUseCase getCurrentPosition,
    required StartGuidanceUseCase startGuidance,
    required StopGuidanceUseCase stopGuidance,
    required WatchGuidanceUseCase watchGuidance,
    required RememberPlaceUseCase rememberPlace,
    required ForgetPlaceUseCase forgetPlace,
    required SetSavedPlaceUseCase setSavedPlace,
    required AcknowledgeDisclosureUseCase acknowledgeDisclosure,
    @ignoreParam Duration debounce = defaultDebounce,
  }) : _getBook = getBook,
       _searchPlaces = searchPlaces,
       _planRoute = planRoute,
       _getCurrentPosition = getCurrentPosition,
       _startGuidance = startGuidance,
       _stopGuidance = stopGuidance,
       _watchGuidance = watchGuidance,
       _rememberPlace = rememberPlace,
       _forgetPlace = forgetPlace,
       _setSavedPlace = setSavedPlace,
       _acknowledgeDisclosure = acknowledgeDisclosure,
       _debounce = debounce,
       super(const NavigationState()) {
    on<NavigationStarted>(_onStarted);
    on<NavigationQueryChanged>(
      _onQueryChanged,
      transformer: (events, mapper) =>
          events.debounceTime(_debounce).switchMap(mapper),
    );
    on<NavigationPlaceChosen>(_onPlaceChosen, transformer: restartable());
    on<NavigationRouteRetried>(_onRouteRetried);
    on<NavigationPinRequested>(_onPinRequested);
    on<NavigationPinDropped>(_onPinDropped);
    on<NavigationSearchRequested>(_onSearchRequested);
    on<NavigationDisclosureAccepted>(_onDisclosureAccepted);
    on<NavigationGuidanceStarted>(_onGuidanceStarted, transformer: droppable());
    on<NavigationGuidanceStopped>(_onGuidanceStopped);
    on<NavigationPlaceForgotten>(_onPlaceForgotten);
    on<NavigationSavedChanged>(_onSavedChanged);
  }

  static const Duration defaultDebounce = Duration(milliseconds: 500);
  static const int coordinateDecimals = 5;

  final GetPlacesBookUseCase _getBook;
  final SearchPlacesUseCase _searchPlaces;
  final PlanRouteUseCase _planRoute;
  final GetCurrentPositionUseCase _getCurrentPosition;
  final StartGuidanceUseCase _startGuidance;
  final StopGuidanceUseCase _stopGuidance;
  final WatchGuidanceUseCase _watchGuidance;
  final RememberPlaceUseCase _rememberPlace;
  final ForgetPlaceUseCase _forgetPlace;
  final SetSavedPlaceUseCase _setSavedPlace;
  final AcknowledgeDisclosureUseCase _acknowledgeDisclosure;
  final Duration _debounce;

  Future<void> _onStarted(
    NavigationStarted event,
    Emitter<NavigationState> emit,
  ) async {
    final book = await _getBook();
    if (emit.isDone) {
      return;
    }
    emit(
      book.fold(
        (failure) => state.copyWith(loaded: true, searchFailure: failure),
        (book) => state.copyWith(loaded: true, book: book),
      ),
    );
    await emit.forEach<GuidanceSnapshot>(
      _watchGuidance(),
      onData: _withGuidance,
      onError: (error, stackTrace) {
        AppLogger.warning(
          'Navigation guidance stream failed',
          error: error,
          stackTrace: stackTrace,
        );
        return state;
      },
    );
  }

  NavigationState _withGuidance(GuidanceSnapshot snapshot) {
    final guiding =
        snapshot.active || snapshot.status == GuidanceStatus.arrived;
    if (guiding) {
      return state.copyWith(
        stage: NavigationStage.guiding,
        guidance: snapshot,
        destination: snapshot.destination ?? state.destination,
        route: snapshot.route ?? state.route,
      );
    }
    if (state.stage == NavigationStage.guiding) {
      return state.copyWith(
        stage: NavigationStage.search,
        guidance: snapshot,
        destination: null,
        route: null,
      );
    }
    return state.copyWith(guidance: snapshot);
  }

  Future<void> _onQueryChanged(
    NavigationQueryChanged event,
    Emitter<NavigationState> emit,
  ) async {
    final text = event.query.trim();
    if (text.length < NavigationState.minQueryLength || !state.canSearch) {
      emit(
        state.copyWith(
          query: event.query,
          results: const [],
          searching: false,
          searchFailure: null,
        ),
      );
      return;
    }
    emit(
      state.copyWith(query: event.query, searching: true, searchFailure: null),
    );
    final result = await _searchPlaces(
      params: SearchPlacesParams(query: text, languageCode: event.languageCode),
    );
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(searching: false, searchFailure: failure),
        (places) => state.copyWith(searching: false, results: places),
      ),
    );
  }

  Future<void> _onPlaceChosen(
    NavigationPlaceChosen event,
    Emitter<NavigationState> emit,
  ) async {
    emit(
      state.copyWith(
        stage: NavigationStage.preview,
        destination: event.place,
        route: null,
        routing: true,
        routeFailure: null,
        noGps: false,
      ),
    );
    final here = await _getCurrentPosition();
    if (emit.isDone) {
      return;
    }
    if (here == null) {
      emit(state.copyWith(routing: false, noGps: true));
      return;
    }
    final result = await _planRoute(
      params: PlanRouteParams(from: here, to: event.place.point),
    );
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) =>
            state.copyWith(here: here, routing: false, routeFailure: failure),
        (route) => state.copyWith(here: here, routing: false, route: route),
      ),
    );
  }

  void _onRouteRetried(
    NavigationRouteRetried event,
    Emitter<NavigationState> emit,
  ) {
    final destination = state.destination;
    if (destination != null) {
      add(NavigationPlaceChosen(destination));
    }
  }

  Future<void> _onPinRequested(
    NavigationPinRequested event,
    Emitter<NavigationState> emit,
  ) async {
    emit(state.copyWith(stage: NavigationStage.pick, picked: null));
    final here = await _getCurrentPosition();
    if (emit.isDone) {
      return;
    }
    if (here != null) {
      emit(state.copyWith(here: here));
    }
  }

  void _onPinDropped(
    NavigationPinDropped event,
    Emitter<NavigationState> emit,
  ) {
    final point = event.point;
    emit(
      state.copyWith(
        picked: Place(
          name: '',
          point: point,
          detail:
              '${point.latitude.toStringAsFixed(coordinateDecimals)}, '
              '${point.longitude.toStringAsFixed(coordinateDecimals)}',
        ),
      ),
    );
  }

  void _onSearchRequested(
    NavigationSearchRequested event,
    Emitter<NavigationState> emit,
  ) {
    emit(
      state.copyWith(
        stage: NavigationStage.search,
        picked: null,
        destination: null,
        route: null,
        routing: false,
        routeFailure: null,
        noGps: false,
      ),
    );
  }

  Future<void> _onDisclosureAccepted(
    NavigationDisclosureAccepted event,
    Emitter<NavigationState> emit,
  ) async {
    final result = await _acknowledgeDisclosure();
    if (emit.isDone) {
      return;
    }
    emit(
      result.fold(
        (failure) => state.copyWith(searchFailure: failure),
        (book) => state.copyWith(book: book),
      ),
    );
  }

  Future<void> _onGuidanceStarted(
    NavigationGuidanceStarted event,
    Emitter<NavigationState> emit,
  ) async {
    final route = state.route;
    final destination = state.destination;
    if (route == null || destination == null) {
      return;
    }
    await _startGuidance(
      params: StartGuidanceParams(route: route, destination: destination),
    );
    final result = await _rememberPlace(place: destination);
    if (emit.isDone) {
      return;
    }
    result.fold(
      (failure) => AppLogger.warning(
        'Failed to remember navigation place: ${failure.messageKey}',
      ),
      (book) => emit(state.copyWith(book: book)),
    );
  }

  Future<void> _onGuidanceStopped(
    NavigationGuidanceStopped event,
    Emitter<NavigationState> emit,
  ) => _stopGuidance();

  Future<void> _onPlaceForgotten(
    NavigationPlaceForgotten event,
    Emitter<NavigationState> emit,
  ) async {
    final result = await _forgetPlace(place: event.place);
    if (emit.isDone) {
      return;
    }
    result.fold(
      (failure) => AppLogger.warning(
        'Failed to forget navigation place: ${failure.messageKey}',
      ),
      (book) => emit(state.copyWith(book: book)),
    );
  }

  Future<void> _onSavedChanged(
    NavigationSavedChanged event,
    Emitter<NavigationState> emit,
  ) async {
    final result = await _setSavedPlace(
      params: SetSavedPlaceParams(kind: event.kind, place: event.place),
    );
    if (emit.isDone) {
      return;
    }
    result.fold(
      (failure) => AppLogger.warning(
        'Failed to save navigation place: ${failure.messageKey}',
      ),
      (book) => emit(state.copyWith(book: book)),
    );
  }
}
