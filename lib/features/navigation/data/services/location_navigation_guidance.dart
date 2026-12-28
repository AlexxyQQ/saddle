import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/data/helpers/navigation_frames.dart';
import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../../../../core/services/vehicle/domain/enums/maneuver.dart';
import '../../../analytics/domain/entities/geo_fix.dart';
import '../../../ride_assist/domain/services/navigation_session.dart';
import '../../domain/entities/geo_point.dart';
import '../../domain/entities/guidance_snapshot.dart';
import '../../domain/entities/nav_route.dart';
import '../../domain/entities/place.dart';
import '../../domain/enums/guidance_status.dart';
import '../../domain/helpers/off_route_watch.dart';
import '../../domain/helpers/reroute_throttle.dart';
import '../../domain/helpers/route_tracker.dart';
import '../../domain/params/plan_route_params.dart';
import '../../domain/params/start_guidance_params.dart';
import '../../domain/repositories/navigation_repository.dart';
import '../../domain/services/navigation_guidance.dart';
import '../../domain/services/navigation_location.dart';

@LazySingleton(as: INavigationGuidance)
class LocationNavigationGuidance implements INavigationGuidance {
  LocationNavigationGuidance({
    required INavigationLocation location,
    required INavigationRepository repository,
    required INavigationSession display,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _location = location,
       _repository = repository,
       _display = display,
       _clock = clock;

  static const Duration watchdogEvery = Duration(seconds: 3);
  static const Duration reopenAfter = Duration(seconds: 5);
  static const Duration clearAfterArrival = Duration(seconds: 10);
  static const int gpsLostAfterMs = 10000;
  static const int reopenEveryMs = 15000;

  final INavigationLocation _location;
  final INavigationRepository _repository;
  final INavigationSession _display;
  final DateTime Function() _clock;
  final _state = BehaviorSubject<GuidanceSnapshot>.seeded(
    const GuidanceSnapshot(),
  );

  StreamSubscription<GeoFix>? _fixes;
  StreamSubscription<void>? _signals;
  Timer? _watchdog;
  Timer? _retry;
  Timer? _clear;
  RouteTracker? _tracker;
  Place? _destination;
  NavRoute? _route;
  OffRouteWatch _offRoute = OffRouteWatch();
  RerouteThrottle _throttle = RerouteThrottle();
  (Maneuver, int, String, bool)? _published;
  bool _rerouting = false;
  int _generation = 0;
  int _heardAt = 0;
  int _openedAt = 0;

  int get _now => _clock().millisecondsSinceEpoch;

  @override
  GuidanceSnapshot get current => _state.value;

  @override
  Stream<GuidanceSnapshot> watch() => _state.stream;

  @override
  Future<void> start({required StartGuidanceParams params}) async {
    _release();
    final generation = ++_generation;
    final tracker = RouteTracker(route: params.route);
    _tracker = tracker;
    _route = params.route;
    _destination = params.destination;
    _offRoute = OffRouteWatch();
    _throttle = RerouteThrottle();
    _published = null;
    _rerouting = false;
    _heardAt = _now;
    final first = tracker.stepFor(
      progress: tracker.project(position: params.route.shape.first),
    );
    _emit(status: GuidanceStatus.acquiring, step: first);
    await _publish(first);
    if (generation != _generation) {
      return;
    }
    _open();
    _signals = _location.watchReopen().listen(
      (_) => _open(),
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Navigation location signals failed',
        error: error,
        stackTrace: stack,
      ),
    );
    _watchdog = Timer.periodic(watchdogEvery, (_) => _tick());
  }

  @override
  Future<void> stop() async {
    _generation++;
    _release();
    _tracker = null;
    _route = null;
    _destination = null;
    _published = null;
    _rerouting = false;
    if (!_state.isClosed) {
      _state.add(const GuidanceSnapshot());
    }
    await _end();
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await stop();
    await _state.close();
  }

  void _open() {
    unawaited(_fixes?.cancel());
    _retry?.cancel();
    _retry = null;
    _openedAt = _now;
    _fixes = _location.watchFixes().listen(
      _onFix,
      onError: _onFixError,
      onDone: _onFixDone,
    );
  }

  void _onFixError(Object error, StackTrace stack) {
    AppLogger.warning(
      'Navigation location failed',
      error: error,
      stackTrace: stack,
    );
    _lost();
  }

  void _onFixDone() {
    _fixes = null;
    _lost();
  }

  void _lost() {
    if (_tracker == null) {
      return;
    }
    if (_state.value.status != GuidanceStatus.arrived) {
      _emit(status: GuidanceStatus.gpsLost);
    }
    _retry ??= Timer(reopenAfter, _open);
  }

  void _tick() {
    final now = _now;
    if (_tracker == null || !_state.value.status.isActive) {
      return;
    }
    if (now - _heardAt <= gpsLostAfterMs) {
      return;
    }
    if (_state.value.status != GuidanceStatus.gpsLost) {
      _emit(status: GuidanceStatus.gpsLost);
    }
    if (now - _openedAt >= reopenEveryMs) {
      _open();
    }
  }

  void _onFix(GeoFix fix) {
    final tracker = _tracker;
    if (tracker == null || _state.value.status == GuidanceStatus.arrived) {
      return;
    }
    _heardAt = _now;
    if (fix.accuracyM > OffRouteWatch.maxAccuracyM) {
      return;
    }
    final position = GeoPoint(latitude: fix.latitude, longitude: fix.longitude);
    final progress = tracker.project(position: position);
    if (RouteTracker.arrived(
      remainingM: progress.remainingM,
      accuracyM: fix.accuracyM,
    )) {
      unawaited(_arrive(position: position));
      return;
    }
    final off = _offRoute.observe(
      lateralM: progress.lateralM,
      accuracyM: fix.accuracyM,
      t: fix.t,
    );
    if (off) {
      unawaited(_reroute(position: position));
      return;
    }
    final status = _rerouting
        ? GuidanceStatus.rerouting
        : GuidanceStatus.guiding;
    final step = tracker.stepFor(progress: progress);
    _emit(status: status, step: step, position: position);
    unawaited(_publish(step));
  }

  Future<void> _reroute({required GeoPoint position}) async {
    final destination = _destination;
    if (destination == null) {
      return;
    }
    if (_rerouting || !_throttle.allow(now: _now)) {
      _emit(position: position);
      return;
    }
    final generation = _generation;
    _rerouting = true;
    _throttle.attempted(now: _now);
    _emit(status: GuidanceStatus.rerouting, position: position);
    final result = await _repository.planRoute(
      params: PlanRouteParams(from: position, to: destination.point),
    );
    if (generation != _generation) {
      return;
    }
    _rerouting = false;
    await result.fold(
      (failure) async {
        _throttle.failed(now: _now);
        _emit(status: GuidanceStatus.noData, position: position);
      },
      (route) async {
        _throttle.succeeded();
        _offRoute.reset();
        final tracker = RouteTracker(route: route);
        _tracker = tracker;
        _route = route;
        final step = tracker.stepFor(
          progress: tracker.project(position: position),
        );
        _emit(status: GuidanceStatus.guiding, step: step, position: position);
        await _publish(step);
      },
    );
  }

  Future<void> _arrive({required GeoPoint position}) async {
    final generation = _generation;
    final last = _route?.maneuvers.lastOrNull;
    final step = NavStep(
      distanceToTurnM: 0,
      etaSeconds: 0,
      distanceLeftM: 0,
      maneuver: Maneuver.destination,
      instruction: last?.instruction ?? '',
    );
    _emit(status: GuidanceStatus.arrived, step: step, position: position);
    unawaited(_fixes?.cancel());
    _fixes = null;
    _watchdog?.cancel();
    _watchdog = null;
    _retry?.cancel();
    _retry = null;
    await _publish(step);
    if (generation != _generation) {
      return;
    }
    _clear = Timer(clearAfterArrival, () => unawaited(_end()));
  }

  Future<void> _publish(NavStep step) async {
    final key = NavigationFrames.repeatKey(step: step);
    if (key == _published) {
      return;
    }
    _published = key;
    try {
      await _display.guide(step: step);
    } on Object catch (error, stack) {
      if (_published == key) {
        _published = null;
      }
      AppLogger.warning(
        'Navigation step not shown',
        error: error,
        stackTrace: stack,
      );
    }
  }

  Future<void> _end() async {
    try {
      await _display.endGuidance();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Navigation display not cleared',
        error: error,
        stackTrace: stack,
      );
    }
  }

  void _release() {
    _watchdog?.cancel();
    _retry?.cancel();
    _clear?.cancel();
    _watchdog = null;
    _retry = null;
    _clear = null;
    unawaited(_fixes?.cancel());
    unawaited(_signals?.cancel());
    _fixes = null;
    _signals = null;
  }

  void _emit({GuidanceStatus? status, NavStep? step, GeoPoint? position}) {
    if (_state.isClosed) {
      return;
    }
    final before = _state.value;
    _state.add(
      GuidanceSnapshot(
        status: status ?? before.status,
        route: _route,
        destination: _destination,
        step: step ?? before.step,
        position: position ?? before.position,
      ),
    );
  }
}
