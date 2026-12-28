import 'dart:async';

import 'package:injectable/injectable.dart';
import 'package:rxdart/rxdart.dart';

import '../../../../core/services/logger/data/app_logger.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import '../../../../core/services/vehicle/domain/enums/vehicle_link_status.dart';
import '../../../../core/services/vehicle/domain/vehicle_link.dart';
import '../../domain/entities/contact_delivery.dart';
import '../../domain/entities/crash_alert_settings.dart';
import '../../domain/entities/crash_alert_status.dart';
import '../../domain/entities/crash_alert_texts.dart';
import '../../domain/entities/crash_countdown.dart';
import '../../domain/entities/crash_impact.dart';
import '../../domain/entities/crash_motion.dart';
import '../../domain/entities/crash_position.dart';
import '../../domain/enums/crash_phase.dart';
import '../../domain/enums/crash_verdict.dart';
import '../../domain/enums/sms_delivery_status.dart';
import '../../domain/helpers/crash_arming.dart';
import '../../domain/helpers/crash_detector.dart';
import '../../domain/helpers/crash_map_link.dart';
import '../../domain/helpers/crash_speed_picker.dart';
import '../../domain/repositories/crash_alert_repository.dart';
import '../../domain/services/crash_alert_service.dart';
import '../data_sources/local/crash_alert_local_data_source.dart';
import '../data_sources/remote/crash_alert_platform_data_source.dart';
import '../data_sources/remote/crash_position_data_source.dart';
import '../models/crash_countdown_model.dart';

@LazySingleton(as: ICrashAlertService)
class SensorCrashAlertService implements ICrashAlertService {
  SensorCrashAlertService({
    required IVehicleLink link,
    required ICrashAlertRepository repository,
    required ICrashAlertPlatformDataSource platform,
    required ICrashPositionDataSource positions,
    required ICrashAlertLocalDataSource local,
    @ignoreParam int Function()? clock,
    @ignoreParam Duration tick = defaultTick,
  }) : _link = link,
       _repository = repository,
       _platform = platform,
       _positions = positions,
       _local = local,
       _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch),
       _tick = tick {
    _status = BehaviorSubject.seeded(
      CrashAlertStatus(messageMode: _platform.messageMode),
    );
  }

  static const Duration defaultTick = Duration(seconds: 1);
  static const String _name = 'CrashAlert';

  final IVehicleLink _link;
  final ICrashAlertRepository _repository;
  final ICrashAlertPlatformDataSource _platform;
  final ICrashPositionDataSource _positions;
  final ICrashAlertLocalDataSource _local;
  final int Function() _clock;
  final Duration _tick;
  final CrashDetector _detector = CrashDetector();
  final CrashArming _arming = CrashArming();
  final List<StreamSubscription<Object?>> _subscriptions = [];
  late final BehaviorSubject<CrashAlertStatus> _status;
  StreamSubscription<CrashPosition>? _fixes;
  CrashAlertSettings _settings = const CrashAlertSettings();
  CrashAlertTexts? _texts;
  CrashPosition? _lastFix;
  Timer? _ticker;
  Timer? _deadline;
  Completer<void>? _settingsReady;
  bool _started = false;
  bool _starting = false;
  bool _disposed = false;
  bool _armed = false;
  int _generation = 0;
  double? _linkKmh;
  int? _linkAtMs;
  double? _gpsKmh;
  int? _gpsAtMs;

  @override
  CrashAlertStatus get current => _status.value;

  @override
  Stream<CrashAlertStatus> get status => _status.stream;

  @override
  void publishTexts({required CrashAlertTexts texts}) {
    final changed = _texts != texts;
    _texts = texts;
    final countdown = current.countdown;
    if (changed && current.phase == CrashPhase.counting && countdown != null) {
      if (countdown.hasExpired(nowMs: _clock())) {
        unawaited(_expire());
      } else {
        unawaited(_show(countdown: countdown));
      }
    }
  }

  @override
  Future<void> start() async {
    if (_started || _disposed || !_platform.supported) {
      return;
    }
    _started = true;
    final settingsReady = _settingsReady = Completer<void>();
    _onTelemetry(_link.currentTelemetry);
    _subscriptions
      ..add(
        _repository.watchSettings().listen(
          (settings) {
            _onSettings(settings);
            if (!settingsReady.isCompleted) {
              settingsReady.complete();
            }
          },
          onError: (Object error, StackTrace stack) {
            _logError('Crash alert settings failed', error, stack);
            if (!settingsReady.isCompleted) {
              settingsReady.complete();
            }
          },
          onDone: () {
            if (!settingsReady.isCompleted) {
              settingsReady.complete();
            }
          },
        ),
      )
      ..add(
        _link.status.listen(
          _onLinkStatus,
          onError: (Object error, StackTrace stack) =>
              _logError('Crash alert link status failed', error, stack),
        ),
      )
      ..add(
        _link.telemetry.listen(
          _onTelemetry,
          onError: (Object error, StackTrace stack) =>
              _logError('Crash alert telemetry failed', error, stack),
        ),
      )
      ..add(
        _platform.impacts().listen(
          _onImpact,
          onError: (Object error, StackTrace stack) =>
              _logError('Crash alert impacts failed', error, stack),
        ),
      )
      ..add(
        _platform.motions().listen(
          _onMotion,
          onError: (Object error, StackTrace stack) =>
              _logError('Crash alert motions failed', error, stack),
        ),
      )
      ..add(
        _platform.okPresses().listen(
          (_) => unawaited(confirmOk()),
          onError: (Object error, StackTrace stack) =>
              _logError('Crash alert OK press failed', error, stack),
        ),
      );
    await settingsReady.future;
    if (_disposed) {
      return;
    }
    await _guarded(_restore);
  }

  @override
  Future<void> confirmOk() async {
    if (!_starting && current.phase != CrashPhase.counting) {
      return;
    }
    final generation = ++_generation;
    _starting = false;
    _deadline?.cancel();
    _deadline = null;
    await _guarded(() async {
      await _platform.clearAlert();
      await _local.clearCountdown();
    });
    if (_disposed || generation != _generation) {
      return;
    }
    _detector.reset();
    _emit(CrashAlertStatus(messageMode: _platform.messageMode));
  }

  @override
  Future<void> startTest() => _begin(isTest: true);

  @override
  Future<void> composeMessage() async {
    final body = current.smsBody;
    if (body == null || _settings.contacts.isEmpty) {
      return;
    }
    var presented = false;
    await _guarded(() async {
      presented = await _platform.composeSms(
        numbers: [for (final c in _settings.contacts) c.number],
        text: body,
      );
    });
    _emit(current.copyWith(composerFailed: !presented));
  }

  @override
  Future<void> dismiss() async {
    if (current.phase != CrashPhase.finished) {
      return;
    }
    _emit(CrashAlertStatus(messageMode: _platform.messageMode));
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    _disposed = true;
    _generation++;
    _starting = false;
    final settingsReady = _settingsReady;
    if (settingsReady != null && !settingsReady.isCompleted) {
      settingsReady.complete();
    }
    _ticker?.cancel();
    _deadline?.cancel();
    await _fixes?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    _subscriptions.clear();
    await _status.close();
  }

  void _onSettings(CrashAlertSettings settings) {
    _settings = settings;
    if (!settings.enabled) {
      _ticker?.cancel();
      _ticker = null;
      _arming.reset();
      _setArmed(armed: false);
      return;
    }
    _ticker ??= Timer.periodic(_tick, (_) => _onTick());
    _onTick();
  }

  void _onLinkStatus(VehicleLinkStatus status) {
    if (!status.isConnected) {
      _linkKmh = null;
    }
    _onTick();
  }

  void _onTelemetry(VehicleTelemetry telemetry) {
    final speed = telemetry.speedKmh;
    _linkKmh = speed?.toDouble();
    _linkAtMs = _clock();
    _feedSpeed();
    _updateArming();
  }

  void _onImpact(CrashImpact impact) {
    if (_armed) {
      _detector.addImpact(atMs: impact.atMs, peakG: impact.peakG);
    }
  }

  void _onMotion(CrashMotion motion) {
    if (_armed) {
      _detector.addMotion(atMs: motion.atMs, deviationG: motion.deviationG);
    }
  }

  void _onFix(CrashPosition fix) {
    _lastFix = fix;
    _gpsKmh = fix.speedKmh;
    _gpsAtMs = _clock();
    _feedSpeed();
  }

  void _onTick() {
    _updateArming();
    if (_armed && current.phase == CrashPhase.idle) {
      final verdict = _detector.evaluate(nowMs: _clock());
      if (verdict == CrashVerdict.crash) {
        unawaited(_begin(isTest: false));
      }
    }
  }

  ({double kmh, int atMs})? _speed() => CrashSpeedPicker.pick(
    linkKmh: _linkKmh,
    linkAtMs: _linkAtMs,
    gpsKmh: _gpsKmh,
    gpsAtMs: _gpsAtMs,
    nowMs: _clock(),
  );

  void _feedSpeed() {
    final speed = _speed();
    if (_armed && speed != null) {
      _detector.addSpeed(atMs: _clock(), kmh: speed.kmh);
    }
  }

  void _updateArming() {
    if (!_settings.enabled) {
      return;
    }
    final armed = _arming.update(
      connected: _link.currentStatus.isConnected,
      speedKmh: _speed()?.kmh,
      movingKmh: CrashDetector.ridingKmh,
      nowMs: _clock(),
    );
    _setArmed(armed: armed);
  }

  void _setArmed({required bool armed}) {
    if (armed == _armed) {
      return;
    }
    _armed = armed;
    unawaited(_guarded(() async => _platform.setSampling(on: armed)));
    if (armed) {
      _fixes = _positions.fixes().listen(
        _onFix,
        onError: (Object error, StackTrace stack) => AppLogger.warning(
          'Crash alert GPS failed',
          error: error,
          stackTrace: stack,
          name: _name,
        ),
      );
    } else {
      unawaited(_fixes?.cancel());
      _fixes = null;
      _lastFix = null;
      _gpsKmh = null;
      _gpsAtMs = null;
      _detector.reset();
    }
  }

  Future<void> _begin({required bool isTest}) async {
    if (_disposed || _starting || current.phase != CrashPhase.idle) {
      return;
    }
    _starting = true;
    final generation = ++_generation;
    try {
      final now = _clock();
      CrashPosition? position = _lastFix;
      if (position == null) {
        await _guarded(() async => position = await _positions.lastKnown());
      }
      if (_disposed || generation != _generation) {
        return;
      }
      final countdown = CrashCountdown(
        startedAtMs: now,
        deadlineMs: now + CrashCountdown.length.inMilliseconds,
        isTest: isTest,
        position: position,
      );
      await _guarded(
        () => _local.writeCountdown(
          countdown: CrashCountdownModel.fromEntity(countdown: countdown),
        ),
      );
      if (_disposed || generation != _generation) {
        await _guarded(_local.clearCountdown);
        return;
      }
      await _enterCounting(countdown: countdown, generation: generation);
    } finally {
      if (generation == _generation) {
        _starting = false;
      }
    }
  }

  Future<void> _enterCounting({
    required CrashCountdown countdown,
    required int generation,
  }) async {
    if (_disposed || generation != _generation) {
      return;
    }
    _emit(
      CrashAlertStatus(
        phase: CrashPhase.counting,
        messageMode: _platform.messageMode,
        isTest: countdown.isTest,
        countdown: countdown,
      ),
    );
    _deadline?.cancel();
    final left = countdown.remainingMs(nowMs: _clock());
    _deadline = Timer(Duration(milliseconds: left), () => unawaited(_expire()));
    await _show(countdown: countdown);
  }

  Future<void> _show({required CrashCountdown countdown}) async {
    final texts = _texts;
    if (texts == null) {
      return;
    }
    await _guarded(
      () => _platform.showAlert(
        deadlineMs: countdown.deadlineMs,
        title: texts.title,
        body: texts.body,
        okLabel: texts.okLabel,
        endBody: texts.endBody,
        isTest: countdown.isTest,
      ),
    );
  }

  Future<void> _restore() async {
    if (_disposed || _starting || current.phase != CrashPhase.idle) {
      return;
    }
    final generation = _generation;
    final stored = await _local.readCountdown();
    if (stored == null ||
        _disposed ||
        generation != _generation ||
        _starting ||
        current.phase != CrashPhase.idle) {
      return;
    }
    if (await _platform.takeOkPressed()) {
      if (_disposed || generation != _generation) {
        return;
      }
      await _local.clearCountdown();
      await _platform.clearAlert();
      return;
    }
    if (_disposed ||
        generation != _generation ||
        _starting ||
        current.phase != CrashPhase.idle) {
      return;
    }
    final countdown = stored.toEntity();
    if (countdown.hasExpired(nowMs: _clock())) {
      if (!countdown.isTest && _texts == null) {
        return;
      }
      _emit(
        CrashAlertStatus(
          phase: CrashPhase.counting,
          messageMode: _platform.messageMode,
          isTest: countdown.isTest,
          countdown: countdown,
        ),
      );
      await _expire();
      return;
    }
    await _enterCounting(countdown: countdown, generation: generation);
  }

  Future<void> _expire() async {
    final countdown = current.countdown;
    if (_disposed ||
        current.phase != CrashPhase.counting ||
        countdown == null) {
      return;
    }
    if (!countdown.isTest && _texts == null) {
      return;
    }
    final generation = _generation;
    _deadline?.cancel();
    _deadline = null;
    await _guarded(() async {
      await _local.clearCountdown();
      await _platform.clearAlert();
    });
    if (_disposed ||
        generation != _generation ||
        current.phase != CrashPhase.counting ||
        current.countdown != countdown) {
      return;
    }
    if (countdown.isTest) {
      _emit(current.copyWith(phase: CrashPhase.finished));
      return;
    }
    final position = countdown.position;
    final body = _texts?.smsBody(
      mapLinks: position == null ? null : CrashMapLink.both(position: position),
    );
    final contacts = _settings.contacts;
    final deliveries = [for (final c in contacts) ContactDelivery(contact: c)];
    if (!_platform.messageMode.sendsByItself || body == null) {
      _emit(
        current.copyWith(
          phase: CrashPhase.finished,
          deliveries: deliveries,
          smsBody: body,
        ),
      );
      if (!_platform.messageMode.sendsByItself) {
        await composeMessage();
      }
      return;
    }
    _emit(
      current.copyWith(
        phase: CrashPhase.sending,
        deliveries: deliveries,
        smsBody: body,
      ),
    );
    for (var i = 0; i < deliveries.length; i++) {
      var result = SmsDeliveryStatus.failed;
      await _guarded(() async {
        result = await _platform.sendSms(
          number: deliveries[i].contact.number,
          text: body,
        );
      });
      if (_disposed || generation != _generation) {
        return;
      }
      deliveries[i] = deliveries[i].copyWith(status: result);
      _emit(current.copyWith(deliveries: List.of(deliveries)));
    }
    _emit(current.copyWith(phase: CrashPhase.finished));
  }

  void _emit(CrashAlertStatus status) {
    if (!_status.isClosed) {
      _status.add(status);
    }
  }

  void _logError(String message, Object error, StackTrace stack) =>
      AppLogger.warning(message, error: error, stackTrace: stack, name: _name);

  Future<void> _guarded(Future<void> Function() action) async {
    try {
      await action();
    } on Object catch (error, stack) {
      _logError('Crash alert step failed', error, stack);
    }
  }
}
