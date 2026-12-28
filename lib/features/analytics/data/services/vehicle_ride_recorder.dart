import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/generic/data/async_lock.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../../../../core/services/vehicle/domain/entities/ride_activity.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/ride_location_state.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/garage_store.dart';
import '../../../../core/services/vehicle/domain/ride_activity_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../../ride_assist/domain/services/navigation_session.dart';
import '../../domain/entities/geo_fix.dart';
import '../../domain/entities/ride_sample.dart';
import '../../domain/entities/ride_track.dart';
import '../../domain/entities/ride_turn.dart';
import '../../domain/enums/fix_verdict.dart';
import '../../domain/enums/location_fix.dart';
import '../../domain/helpers/ride_math.dart';
import '../../domain/helpers/ride_zone.dart';
import '../../domain/helpers/track_filter.dart';
import '../../domain/params/save_ride_params.dart';
import '../../domain/services/ride_recorder.dart';
import '../data_sources/local/ride_local_data_source.dart';
import '../data_sources/local/ride_settings_data_source.dart';
import '../data_sources/remote/ride_place_data_source.dart';
import '../enums/location_signal.dart';

@LazySingleton(as: IRideRecorder)
class VehicleRideRecorder implements IRideRecorder {
  VehicleRideRecorder({
    required IVehicleLink link,
    required INavigationSession navigation,
    required IRideLocalDataSource local,
    required IRideSettingsDataSource settings,
    required IRidePlaceDataSource places,
    required IGarageStore garage,
    required IRideActivityStore activity,
    @ignoreParam DateTime Function() clock = DateTime.now,
    @ignoreParam RideZone zone = RideZone.local,
  }) : _link = link,
       _navigation = navigation,
       _local = local,
       _settings = settings,
       _places = places,
       _garage = garage,
       _activity = activity,
       _clock = clock,
       _zone = zone {
    _activitySubscription = Rx.combineLatest2(
      _recording,
      _fix,
      (bool recording, LocationFix fix) => RideActivity(
        recording: recording,
        location: recording ? _locationOf(fix) : RideLocationState.off,
      ),
    ).distinct().listen((activity) => _activity.update(activity: activity));
  }

  static const int staleMs = 10000;
  static const int idleEndMs = 10 * 60000;
  static const int fixStaleMs = 10000;
  static const int stallMs = 30000;
  static const Duration firstRetry = Duration(seconds: 2);
  static const Duration maxRetry = Duration(seconds: 30);

  final IVehicleLink _link;
  final INavigationSession _navigation;
  final IRideLocalDataSource _local;
  final IRideSettingsDataSource _settings;
  final IRidePlaceDataSource _places;
  final IGarageStore _garage;
  final IRideActivityStore _activity;
  final DateTime Function() _clock;
  final RideZone _zone;
  final _recording = BehaviorSubject<bool>.seeded(false);
  final _track = BehaviorSubject<RideTrack>.seeded(const RideTrack());
  final _fix = BehaviorSubject<LocationFix>.seeded(LocationFix.off);

  @override
  Stream<RideTrack> watchTrack() => _track.stream;

  @override
  LocationFix get locationFix => _fix.value;

  @override
  Stream<LocationFix> watchLocationFix() => _fix.stream.distinct();

  @override
  Stream<RideLocationState> watchLocation() =>
      _fix.stream.map(_locationOf).distinct();

  bool _hadFix = false;

  RideLocationState _locationOf(LocationFix fix) => switch (fix) {
    LocationFix.off => RideLocationState.off,
    LocationFix.good || LocationFix.weak => RideLocationState.fixed,
    LocationFix.searching =>
      _hadFix ? RideLocationState.lost : RideLocationState.acquiring,
    LocationFix.unavailable =>
      _hadFix ? RideLocationState.lost : RideLocationState.denied,
  };

  final _lock = AsyncLock();
  final Zone _callbackZone = Zone.current;
  final _turns = <RideTurn>[];
  final _saving = <Future<void>>{};

  late final StreamSubscription<RideActivity> _activitySubscription;
  StreamSubscription<VehicleTelemetry>? _telemetry;
  StreamSubscription<VehicleLinkStatus>? _status;
  StreamSubscription<GeoFix>? _positions;
  StreamSubscription<LocationSignal>? _signals;
  Timer? _retry;
  bool _tracking = false;
  bool _disposed = false;
  int _retries = 0;
  int _heardAt = 0;
  TrackFilter? _filter;
  GeoFix? _prewarmFix;
  int? _fixAt;
  int? _sampledPointAt;
  Timer? _ticker;
  int? _telemetryAt;
  List<RideSample>? _current;
  String? _bike;
  Future<String?>? _fromPlace;
  int _lastMovingAt = 0;

  @override
  bool get isRecording => _recording.value;

  bool get isSaving => _saving.isNotEmpty;

  @override
  Stream<bool> watchRecording() => _recording.stream.distinct();

  @override
  void start() {
    if (_ticker != null || _disposed) {
      return;
    }
    final bike = _garage.current.selectedAddress;
    if (bike != null) {
      unawaited(_adopt(bike: bike));
    }
    _telemetry = _link.telemetry.listen(
      (_) => _telemetryAt = _now(),
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Ride telemetry stream failed',
        error: error,
        stackTrace: stack,
      ),
    );
    _status = _link.status.listen(
      (status) {
        if (status.isConnected) {
          unawaited(_lock.synchronized(_prewarm));
        } else {
          _telemetryAt = null;
          unawaited(_lock.synchronized(_end));
        }
      },
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Ride link status stream failed',
        error: error,
        stackTrace: stack,
      ),
    );
    _ticker = Timer.periodic(
      const Duration(milliseconds: RideMath.sampleMs),
      (_) => unawaited(_lock.synchronized(_tick)),
    );
  }

  @override
  Future<void> stop() async {
    _ticker?.cancel();
    _ticker = null;
    final telemetry = _telemetry?.cancel();
    _telemetry = null;
    _telemetryAt = null;
    await _status?.cancel();
    _status = null;
    await telemetry;
    await _lock.synchronized(_end);
    while (_saving.isNotEmpty) {
      await Future.wait(List.of(_saving));
    }
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    _disposed = true;
    await stop();
    await _activitySubscription.cancel();
    await _recording.close();
    await _track.close();
    await _fix.close();
  }

  Future<void> _prewarm() async {
    if (_ticker != null &&
        _link.currentStatus.isConnected &&
        _settings.recordRides()) {
      _startTracking();
    }
  }

  Future<void> _end() => _finish(keepTracking: false);

  int _now() => _clock().millisecondsSinceEpoch;

  Future<void> _adopt({required String bike}) async {
    try {
      await _local.adoptUnassigned(bike: bike);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Unassigned rides were not adopted',
        error: error,
        stackTrace: stack,
      );
    }
  }

  Future<void> _tick() async {
    final now = _now();
    final active = _link.currentStatus.isConnected && _settings.recordRides();
    final received = _telemetryAt;
    final fresh = received != null && now - received < staleMs;
    final telemetry = fresh ? _link.currentTelemetry : const VehicleTelemetry();
    final speed = telemetry.speedKmh;
    final moving = (speed ?? 0) >= RideMath.movingKmh;
    final ride = _current;
    if (!active) {
      await _end();
      return;
    }
    _startTracking();
    _watchStall(now: now);
    if (ride == null) {
      if (!moving) {
        return;
      }
      _filter = TrackFilter();
      final prewarmFix = _prewarmFix;
      _prewarmFix = null;
      if (prewarmFix != null && now - prewarmFix.t < fixStaleMs) {
        _onFix(prewarmFix);
      }
      _current = [_sample(now: now, telemetry: telemetry, speed: speed)];
      _turns.clear();
      _noteTurn(now: now);
      _bike = _garage.current.selectedAddress;
      _fromPlace = _place();
      _lastMovingAt = now;
      _recording.add(true);
      return;
    }
    ride.add(_sample(now: now, telemetry: telemetry, speed: speed));
    _noteTurn(now: now);
    _expireFix(now: now);
    if (moving) {
      _lastMovingAt = now;
    } else if (now - _lastMovingAt >= idleEndMs) {
      await _finish(keepTracking: true);
    }
  }

  void _startTracking() {
    if (_tracking) {
      if (_fix.value == LocationFix.off) {
        _fix.add(LocationFix.searching);
      }
      return;
    }
    _tracking = true;
    _retries = 0;
    _track.add(const RideTrack());
    _fix.add(LocationFix.searching);
    _signals = _callbackZone.run(
      () => _places.watchSignals().listen(
        _onSignal,
        onError: (Object error, StackTrace stack) => AppLogger.warning(
          'Ride location signals unavailable',
          error: error,
          stackTrace: stack,
        ),
      ),
    );
    _openFixes();
  }

  void _stopTracking() {
    _tracking = false;
    _retry?.cancel();
    _retry = null;
    unawaited(_signals?.cancel());
    _signals = null;
    unawaited(_positions?.cancel());
    _positions = null;
  }

  void _openFixes() {
    if (_disposed || _fix.isClosed) {
      return;
    }
    _heardAt = _now();
    _positions = _callbackZone.run(
      () => _places.watchFixes().listen(
        _onPosition,
        onError: _onFixError,
        onDone: () {
          _positions = null;
          if (!_fix.isClosed) {
            _fix.add(LocationFix.unavailable);
          }
          _scheduleReopen();
        },
      ),
    );
  }

  void _onFixError(Object error, StackTrace stack) {
    if (!_fix.isClosed) {
      _fix.add(LocationFix.unavailable);
    }
    if (_retries == 0) {
      AppLogger.warning(
        'Ride location unavailable',
        error: error,
        stackTrace: stack,
      );
    }
    _scheduleReopen();
  }

  void _scheduleReopen() {
    if (!_tracking || _disposed || _retry != null) {
      return;
    }
    final backoff = firstRetry * (1 << _retries.clamp(0, 4));
    _retries++;
    _retry = _callbackZone.run(
      () => Timer(
        backoff < maxRetry ? backoff : maxRetry,
        () => unawaited(_lock.synchronized(_reopenFixes)),
      ),
    );
  }

  Future<void> _reopenFixes() async {
    _retry?.cancel();
    _retry = null;
    if (!_tracking ||
        _disposed ||
        (_positions != null && !_places.canReopenFixes())) {
      return;
    }
    final previous = _positions;
    _positions = null;
    await previous?.cancel();
    if (!_tracking || _disposed || _positions != null) {
      return;
    }
    _openFixes();
  }

  void _watchStall({required int now}) {
    if (_positions != null && now - _heardAt >= stallMs) {
      _scheduleReopen();
    }
  }

  void _onSignal(LocationSignal signal) {
    final delivering =
        _positions != null && _retry == null && _now() - _heardAt < fixStaleMs;
    if (signal == LocationSignal.retry && delivering) {
      return;
    }
    _retries = 0;
    unawaited(_lock.synchronized(_reopenFixes));
  }

  void _onPosition(GeoFix fix) {
    _heardAt = _now();
    _retries = 0;
    _retry?.cancel();
    _retry = null;
    _onFix(fix);
  }

  void _onFix(GeoFix fix) {
    final filter = _filter;
    if (!_settings.recordRides() || !_link.currentStatus.isConnected) {
      return;
    }
    if (filter == null) {
      if (TrackFilter().add(fix: fix).isUsable) {
        _prewarmFix = fix;
      }
      return;
    }
    final wasStopped = filter.stopped;
    final verdict = filter.add(fix: fix, moving: _vehicleMoving());
    if (verdict.isUsable) {
      _fixAt = _now();
      _hadFix = true;
      _fix.add(LocationFix.good);
    } else if (verdict != FixVerdict.stale) {
      _hadFix = true;
      _fix.add(LocationFix.weak);
    }
    if (verdict == FixVerdict.accepted || filter.stopped != wasStopped) {
      _track.add(filter.track);
    }
  }

  bool? _vehicleMoving() {
    final received = _telemetryAt;
    if (received == null || _now() - received >= staleMs) {
      return null;
    }
    final speed = _link.currentTelemetry.speedKmh;
    return speed == null ? null : speed >= RideMath.movingKmh;
  }

  void _expireFix({required int now}) {
    final at = _fixAt;
    if (_fix.value.isActive && at != null && now - at >= fixStaleMs) {
      _fix.add(LocationFix.searching);
    }
  }

  NavStep? get _activeRoute {
    final step = _navigation.current;
    return step == null || step.stopped ? null : step;
  }

  RideSample _sample({
    required int now,
    required VehicleTelemetry telemetry,
    required int? speed,
  }) {
    final left = _activeRoute?.distanceLeftM;
    final last = _filter?.last;
    final point = last != null && last.t != _sampledPointAt
        ? (last.latitude, last.longitude)
        : null;
    _sampledPointAt = last?.t ?? _sampledPointAt;
    return RideSample(
      latitude: point?.$1,
      longitude: point?.$2,
      t: now,
      speedKmh: speed,
      odometerTenths: telemetry.odometerTenths,
      tripTenths: telemetry.tripTenths,
      fuel: telemetry.fuelGauge(model: _link.currentModel),
      rangeKm: telemetry.rangeKm,
      rpm: telemetry.rpm,
      instantEconomy: telemetry.instantEconomy,
      averageEconomy: telemetry.averageEconomyKmpl,
      navLeftM: left != null && left > 0 ? left : null,
    );
  }

  void _noteTurn({required int now}) {
    final step = _activeRoute;
    if (step == null) {
      return;
    }
    final last = _turns.lastOrNull;
    final maneuver = step.maneuver.name
        .replaceAllMapped(RegExp('[A-Z]'), (match) => '_${match[0]}')
        .toUpperCase();
    if (last != null &&
        last.instruction == step.instruction &&
        last.maneuver == maneuver) {
      return;
    }
    _turns.add(
      RideTurn(
        t: now,
        instruction: step.instruction,
        maneuver: maneuver,
        distanceToTurnM: step.distanceToTurnM,
        distanceLeftM: step.distanceLeftM,
      ),
    );
  }

  Future<void> _finish({required bool keepTracking}) async {
    final samples = _current;
    final filter = _filter;
    final finalPoint = filter?.last;
    if (samples != null &&
        finalPoint != null &&
        finalPoint.t != _sampledPointAt &&
        samples.last.latitude == null) {
      samples.last = samples.last.copyWith(
        latitude: finalPoint.latitude,
        longitude: finalPoint.longitude,
      );
    }
    _filter = null;
    _prewarmFix = null;
    if (!keepTracking) {
      _stopTracking();
    }
    _hadFix = false;
    _fixAt = null;
    _sampledPointAt = null;
    _track.add(const RideTrack());
    _fix.add(LocationFix.off);
    _current = null;
    _recording.add(false);
    if (samples == null) {
      return;
    }
    final cutoff = _lastMovingAt + RideMath.sampleMs;
    final trimmed = samples.where((sample) => sample.t <= cutoff).toList();
    final kept = _turns.where((turn) => turn.t <= cutoff).toList();
    _turns.clear();
    final from = _fromPlace;
    _fromPlace = null;
    final track = filter?.until(t: cutoff);
    final summary = RideMath.summarize(
      samples: trimmed,
      zone: _zone,
      track: track,
    );
    if (summary == null || !RideMath.worthKeeping(summary: summary)) {
      return;
    }
    final save = _save(
      params: SaveRideParams(
        summary: summary,
        samples: trimmed,
        demo: false,
        turns: kept,
        route: track?.points ?? const [],
        stops: track?.stops ?? const [],
        bike: _bike,
      ),
      from: from,
    );
    _saving.add(save);
    unawaited(save.whenComplete(() => _saving.remove(save)));
  }

  Future<void> _save({
    required SaveRideParams params,
    required Future<String?>? from,
  }) async {
    final (fromPlace, toPlace) = await (
      from ?? Future<String?>.value(),
      _place(),
    ).wait;
    try {
      await _local.save(
        params: params.copyWith(fromPlace: fromPlace, toPlace: toPlace),
      );
    } on Object catch (error, stack) {
      AppLogger.warning('Ride was not saved', error: error, stackTrace: stack);
    }
  }

  Future<String?> _place() async {
    try {
      if (!_settings.recordRides()) {
        return null;
      }
      return await _places.placeHere().timeout(const Duration(seconds: 12));
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Ride place lookup failed',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }
}
