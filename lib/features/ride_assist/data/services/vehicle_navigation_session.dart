import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../../core/error/app_exception.dart';
import '../../../../core/error/failure.dart';
import '../../../../core/error/guard.dart';
import '../../../../core/generic/data/async_lock.dart';
import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/data/helpers/navigation_frames.dart';
import '../../../../core/services/vehicle/domain/call_activity.dart';
import '../../../../core/services/vehicle/domain/entities/nav_step.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import '../../../../core/services/vehicle/domain/enums/maneuver.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_call_state.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_family.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_model.dart';
import '../../../../core/services/vehicle/domain/navigation_activity.dart';
import '../../../../core/services/vehicle/domain/vehicle_display_settings_store.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../../../core/services/vehicle/domain/vehicle_ready_task.dart';
import '../../domain/entities/ride_notice.dart';
import '../../domain/repositories/ride_assist_repository.dart';
import '../../domain/services/navigation_session.dart';

@LazySingleton(as: INavigationSession)
class VehicleNavigationSession
    implements INavigationSession, IVehicleReadyTask {
  VehicleNavigationSession({
    required IVehicleLink link,
    required IRideAssistRepository repository,
    required IVehicleDisplaySettingsStore settings,
    required INavigationActivity navigation,
    required ICallActivity calls,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _link = link,
       _repository = repository,
       _settings = settings,
       _navigation = navigation,
       _calls = calls,
       _clock = clock;

  static const Duration minKeepAliveWait = Duration(milliseconds: 250);
  static const String guidanceKey = 'saddle.guidance';

  final IVehicleLink _link;
  final IRideAssistRepository _repository;
  final IVehicleDisplaySettingsStore _settings;
  final INavigationActivity _navigation;
  final ICallActivity _calls;
  final DateTime Function() _clock;
  final _lock = AsyncLock();
  final _steps = StreamController<NavStep?>.broadcast(sync: true);

  StreamSubscription<RideNotice>? _notices;
  StreamSubscription<VehicleCallState>? _callChanges;
  Timer? _keepAlive;
  NavStep? _step;
  String? _key;
  bool _guided = false;
  int _seq = 0;
  DateTime? _sentAt;
  (Maneuver, int, String, bool)? _lastSent;

  @override
  NavStep? get current => _step;

  bool get _held => _calls.onScreen;

  bool get _connected => _link.currentStatus.isConnected;

  Duration get _resend => _link.currentModel.family.navLayout.resend;

  @override
  Stream<NavStep?> watch() {
    StreamSubscription<NavStep?>? forward;
    late final StreamController<NavStep?> controller;
    controller = StreamController<NavStep?>(
      onListen: () {
        controller.add(_step);
        forward = _steps.stream.listen(
          controller.add,
          onError: controller.addError,
        );
      },
      onCancel: () async {
        await forward?.cancel();
        await controller.close();
      },
    );
    return controller.stream;
  }

  @override
  void start() {
    if (_notices != null) {
      return;
    }
    _link.addReadyTask(task: this);
    _notices = _repository.notices().listen(
      _onNotice,
      onError: (Object error, StackTrace stack) {
        if (!_steps.isClosed) {
          _steps.addError(
            error is AppException
                ? mapExceptionToFailure(error)
                : const Failure.unknown(),
            stack,
          );
        }
        AppLogger.warning(
          'Navigation notices failed',
          error: error,
          stackTrace: stack,
        );
      },
    );
    _callChanges = _calls.changes.listen(
      _onCallState,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Call state stream failed',
        error: error,
        stackTrace: stack,
      ),
    );
  }

  @override
  Future<void> stop() async {
    _keepAlive?.cancel();
    _keepAlive = null;
    final notices = _notices?.cancel();
    final calls = _callChanges?.cancel();
    _notices = null;
    _callChanges = null;
    await notices;
    await calls;
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await stop();
    await _steps.close();
  }

  @override
  Future<void> onReady({
    required IVehicleLink link,
    required VehicleModel model,
  }) async {
    if (_step == null) {
      return;
    }
    _sentAt = null;
    _lastSent = null;
    await _resendCurrent();
    _scheduleKeepAlive();
  }

  @override
  Future<void> guide({required NavStep step}) {
    _guided = true;
    return onStep(key: guidanceKey, step: step);
  }

  @override
  Future<void> endGuidance() {
    _guided = false;
    return onEnded();
  }

  void _onNotice(RideNotice notice) {
    switch (notice) {
      case RideNavigationNotice() ||
              RideNavigationRemovedNotice() ||
              RideNavigationEndedNotice()
          when _guided:
        break;
      case RideNavigationNotice(:final key, :final step):
        unawaited(onStep(key: key, step: step));
      case RideNavigationRemovedNotice(:final key) when key == _key:
        unawaited(onEnded());
      case RideNavigationEndedNotice():
        unawaited(onEnded());
      case RideNavigationRemovedNotice() ||
          RideIncomingCallNotice() ||
          RideCallActiveNotice() ||
          RideCallEndedNotice() ||
          RidePhoneRingingNotice() ||
          RidePhoneOffhookNotice() ||
          RidePhoneIdleNotice() ||
          RideMessageCountsNotice() ||
          RideSmsReceivedNotice():
        break;
    }
  }

  Future<void> onStep({required String key, required NavStep step}) async {
    _key = key;
    final seq = ++_seq;
    _step = step;
    if (!_steps.isClosed) {
      _steps.add(step);
    }
    if (!_readSettings().showTurns) {
      _navigation.update(active: false);
      return;
    }
    _navigation.update(active: true);
    await _lock.synchronized(() async {
      if (seq != _seq || _held || !_connected) {
        return;
      }
      final model = _link.currentModel;
      final repeat = NavigationFrames.repeatKey(step: step);
      final sentAt = _sentAt;
      if (model.family == VehicleFamily.smartXonnect &&
          repeat == _lastSent &&
          sentAt != null &&
          _clock().difference(sentAt) < _resend) {
        return;
      }
      await _send(step: step, model: model);
    });
    _scheduleKeepAlive();
  }

  Future<void> onEnded() async {
    final seq = ++_seq;
    _key = null;
    _keepAlive?.cancel();
    _keepAlive = null;
    await _lock.synchronized(() async {
      final last = _step;
      if (last == null || seq != _seq) {
        return;
      }
      _step = null;
      _sentAt = null;
      _lastSent = null;
      if (!_steps.isClosed) {
        _steps.add(null);
      }
      final wasActive = _navigation.active;
      _navigation.update(active: false);
      if (!wasActive || !_connected || _held) {
        return;
      }
      await _send(
        step: last.copyWith(stopped: true),
        model: _link.currentModel,
      );
      try {
        await _link.sendDisplayText();
      } on Object catch (error, stack) {
        AppLogger.warning(
          'Display text after navigation failed',
          error: error,
          stackTrace: stack,
        );
      }
    });
  }

  void _onCallState(VehicleCallState state) {
    if (!_calls.onScreen && _step != null) {
      unawaited(_resendCurrent());
    }
  }

  Future<void> _resendCurrent() {
    final seq = _seq;
    return _lock.synchronized(() async {
      final step = _step;
      if (step == null ||
          seq != _seq ||
          _held ||
          !_connected ||
          !_readSettings().showTurns) {
        return;
      }
      await _send(step: step, model: _link.currentModel);
    });
  }

  void _scheduleKeepAlive() {
    if (_notices == null ||
        _keepAlive != null ||
        _step == null ||
        !_readSettings().showTurns) {
      return;
    }
    final every = _resend;
    final sentAt = _sentAt;
    final due = sentAt == null
        ? minKeepAliveWait
        : sentAt.add(every).difference(_clock());
    final wait = due < minKeepAliveWait
        ? minKeepAliveWait
        : due > every
        ? every
        : due;
    _keepAlive = Timer(wait, () => unawaited(_tick()));
  }

  Future<void> _tick() async {
    _keepAlive = null;
    final step = _step;
    if (step == null) {
      return;
    }
    final sentAt = _sentAt;
    final due = sentAt == null || _clock().difference(sentAt) >= _resend;
    if (due) {
      await _resendCurrent();
    }
    _scheduleKeepAlive();
  }

  Future<void> _send({
    required NavStep step,
    required VehicleModel model,
  }) async {
    final frames = NavigationFrames.encode(
      model: model,
      step: step,
      vehicleModelCode: _link.currentTelemetry.vehicleModelCode,
    );
    if (frames.isEmpty) {
      return;
    }
    try {
      await _link.sendAll(frames: frames, gap: model.family.navLayout.frameGap);
      _lastSent = NavigationFrames.repeatKey(step: step);
      _sentAt = _clock();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Navigation frames not sent',
        error: error,
        stackTrace: stack,
      );
    }
  }

  VehicleDisplaySettings _readSettings() {
    try {
      return _settings.read();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display settings unreadable',
        error: error,
        stackTrace: stack,
      );
      return const VehicleDisplaySettings();
    }
  }
}
