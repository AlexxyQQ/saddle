import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_reactive_ble/flutter_reactive_ble.dart';
import 'package:injectable/injectable.dart';

import '../../../error/app_exception.dart';
import '../../../generic/data/async_lock.dart';
import '../../lifecycle/domain/app_lifecycle.dart';
import '../../lifecycle/domain/enums/app_lifecycle_status.dart';
import '../../logger/data/app_logger.dart';
import '../domain/ambient_conditions_store.dart';
import '../domain/call_activity.dart';
import '../domain/display_template.dart';
import '../domain/entities/fuel_anchor.dart';
import '../domain/entities/garage.dart';
import '../domain/entities/message_counts.dart';
import '../domain/entities/now_playing.dart';
import '../domain/entities/paired_vehicle.dart';
import '../domain/entities/phone_status.dart';
import '../domain/entities/social_counts.dart';
import '../domain/entities/vehicle_display_settings.dart';
import '../domain/entities/vehicle_profile.dart';
import '../domain/entities/vehicle_telemetry.dart';
import '../domain/enums/display_pin.dart';
import '../domain/enums/vehicle_family.dart';
import '../domain/enums/vehicle_link_status.dart';
import '../domain/enums/vehicle_model.dart';
import '../domain/garage_store.dart';
import '../domain/message_counts_store.dart';
import '../domain/navigation_activity.dart';
import '../domain/now_playing_source.dart';
import '../domain/paired_vehicle_store.dart';
import '../domain/phone_status_source.dart';
import '../domain/range_estimator.dart';
import '../domain/ride_activity_store.dart';
import '../domain/ride_marker.dart';
import '../domain/ride_range_estimator.dart';
import '../domain/text_hold.dart';
import '../domain/vehicle_display_settings_store.dart';
import '../domain/vehicle_link.dart';
import '../domain/vehicle_ready_task.dart';
import 'helpers/ble_status_failure.dart';
import 'helpers/display_template_values.dart';
import 'helpers/frame_builder.dart';
import 'helpers/frame_crypto.dart';
import 'helpers/music_line.dart';
import 'helpers/music_screen_rules.dart';
import 'helpers/native_music_sync.dart';
import 'helpers/pinned_display_text.dart';
import 'helpers/smart_xonnect_protocol.dart';
import 'helpers/social_frames.dart';
import 'helpers/status_frames.dart';
import 'helpers/telemetry_frames.dart';
import 'helpers/text_frames.dart';

@LazySingleton(as: IVehicleLink)
class ReactiveBleVehicleLink implements IVehicleLink, ITextHold {
  ReactiveBleVehicleLink({
    required FlutterReactiveBle ble,
    required IPhoneStatusSource phoneStatus,
    required IVehicleDisplaySettingsStore displaySettings,
    required IPairedVehicleStore pairedStore,
    required IAmbientConditionsStore ambient,
    required IGarageStore garage,
    required INavigationActivity navigation,
    required ICallActivity calls,
    required INowPlayingSource nowPlaying,
    required IMessageCountsStore messageCounts,
    required IRideActivityStore rideActivity,
    required IAppLifecycle lifecycle,
    @ignoreParam Duration setupTimeout = defaultSetupTimeout,
    @ignoreParam Duration statusInterval = StatusFrames.interval,
    @ignoreParam Duration firstRetry = defaultFirstRetry,
    @ignoreParam Duration retry = defaultRetry,
    @ignoreParam Duration adapterTimeout = defaultAdapterTimeout,
    @ignoreParam Duration? writeTimeout,
    @ignoreParam Duration readyTaskTimeout = defaultReadyTaskTimeout,
    @ignoreParam Duration phoneStatusTimeout = defaultPhoneStatusTimeout,
    @ignoreParam DateTime Function() clock = DateTime.now,
  }) : _ble = ble,
       _phoneStatus = phoneStatus,
       _displaySettings = displaySettings,
       _pairedStore = pairedStore,
       _ambient = ambient,
       _garage = garage,
       _navigation = navigation,
       _calls = calls,
       _nowPlaying = nowPlaying,
       _messageCounts = messageCounts,
       _rideActivity = rideActivity,
       _lifecycle = lifecycle,
       _setupTimeout = setupTimeout,
       _interval = statusInterval,
       _firstRetry = firstRetry,
       _retry = retry,
       _adapterTimeout = adapterTimeout,
       _writeTimeout = writeTimeout,
       _readyTaskTimeout = readyTaskTimeout,
       _phoneStatusTimeout = phoneStatusTimeout,
       _clock = clock;

  static const Duration defaultSetupTimeout = Duration(seconds: 15);
  static const Duration defaultFirstRetry = Duration(seconds: 1);
  static const Duration defaultRetry = Duration(seconds: 8);
  static const Duration defaultAdapterTimeout = Duration(seconds: 5);
  static const Duration defaultWriteTimeout = Duration(seconds: 2);
  static const Duration iosWriteTimeout = Duration(seconds: 5);
  static const Duration closeTimeout = Duration(seconds: 2);
  static const Duration defaultReadyTaskTimeout = Duration(seconds: 30);
  static const Duration defaultPhoneStatusTimeout = Duration(seconds: 2);
  static const int maxStatusFailures = 3;
  static const Duration goodbyeTimeout = Duration(milliseconds: 400);
  static const String logName = 'VehicleLink';

  final FlutterReactiveBle _ble;
  final IPhoneStatusSource _phoneStatus;
  final IVehicleDisplaySettingsStore _displaySettings;
  final IPairedVehicleStore _pairedStore;
  final IAmbientConditionsStore _ambient;
  final IGarageStore _garage;
  final INavigationActivity _navigation;
  final ICallActivity _calls;
  final INowPlayingSource _nowPlaying;
  final IMessageCountsStore _messageCounts;
  final IRideActivityStore _rideActivity;
  final IAppLifecycle _lifecycle;
  final Duration _setupTimeout;
  final Duration _interval;
  final Duration _firstRetry;
  final Duration _retry;
  final Duration _adapterTimeout;
  final Duration? _writeTimeout;
  final Duration _readyTaskTimeout;
  final Duration _phoneStatusTimeout;
  final DateTime Function() _clock;
  final _statuses = StreamController<VehicleLinkStatus>.broadcast();
  final _updates = StreamController<VehicleTelemetry>.broadcast();
  final _inbound = StreamController<List<int>>.broadcast();
  final _models = StreamController<VehicleModel>.broadcast();
  final _readies = StreamController<VehicleModel>.broadcast();
  final _readyTasks = <IVehicleReadyTask>[];
  final _lock = AsyncLock();
  final _rideRange = RideRangeEstimator();
  final _musicSync = NativeMusicSync();

  VehicleLinkStatus _status = VehicleLinkStatus.disconnected;
  PairedVehicle? _wanted;
  PairedVehicle? _vehicle;
  VehicleModel? _liveDetected;
  VehicleModel _model = VehicleModel.fallback;
  bool _legacyFirmware = false;
  PhoneStatus _phone = const PhoneStatus();
  String? _sentLineOne;
  String? _sentLineTwo;
  SocialCounts? _sentSocial;
  DateTime? _textHeldUntil;
  NowPlaying? _track;
  NowPlaying? _media;
  DateTime? _mediaAt;
  int _musicPage = 0;
  Characteristic? _writer;
  int _session = 0;
  int _attempt = 0;
  int _channel = 0;
  int _failures = 0;
  bool _dialing = false;
  bool _waitingForPeripheral = false;
  BleStatus _adapterStatus = BleStatus.unknown;
  VehicleTelemetry _aggregate = const VehicleTelemetry();
  VehicleTelemetry _fresh = const VehicleTelemetry();
  StreamSubscription<Garage>? _garageChanges;
  StreamSubscription<BleStatus>? _adapter;
  StreamSubscription<ConnectionStateUpdate>? _connection;
  StreamSubscription<List<int>>? _notifications;
  StreamSubscription<NowPlaying?>? _music;
  StreamSubscription<MessageCounts>? _messages;
  StreamSubscription<AppLifecycleStatus>? _lifecycleChanges;
  Timer? _watchdog;
  Timer? _cyclic;
  Timer? _pauseGuard;
  bool _paused = false;
  int _findMeLeft = 0;
  Timer? _redial;
  Completer<void>? _firstAttempt;
  Future<void>? _closing;
  ({String address, int session, Future<void> done})? _opening;

  @override
  VehicleLinkStatus get currentStatus => _status;

  @override
  Stream<VehicleLinkStatus> get status => _statuses.stream;

  @override
  VehicleTelemetry get currentTelemetry => _aggregate;

  @override
  Stream<VehicleTelemetry> get telemetry => _updates.stream;

  @override
  String? get currentAddress => _wanted?.address;

  @override
  Stream<List<int>> get inboundFrames => _inbound.stream;

  @override
  VehicleModel get currentModel => _model;

  @override
  Stream<VehicleModel> get models => _models.stream;

  @override
  Stream<VehicleModel> get ready => _readies.stream;

  @override
  void addReadyTask({required IVehicleReadyTask task}) {
    if (!_readyTasks.contains(task)) {
      _readyTasks.add(task);
    }
  }

  @override
  Future<void> connect({required PairedVehicle vehicle}) {
    if (_wanted?.address == vehicle.address) {
      return _firstAttempt?.future ?? Future<void>.value();
    }
    final opening = _opening;
    if (opening != null &&
        opening.address == vehicle.address &&
        opening.session == _session) {
      return opening.done;
    }
    final opened = _open(vehicle: vehicle);
    final session = _session;
    final done = opened.whenComplete(() {
      if (_opening?.session == session) {
        _opening = null;
      }
    });
    _opening = (address: vehicle.address, session: session, done: done);
    return done;
  }

  Future<void> _open({required PairedVehicle vehicle}) async {
    final session = _session + 1;
    await disconnect();
    if (session != _session) {
      return;
    }
    final cached = _ble.status;
    final adapter = cached == BleStatus.ready
        ? cached
        : await _ble.statusStream
              .firstWhere((status) => status != BleStatus.unknown)
              .timeout(_adapterTimeout, onTimeout: () => _ble.status);
    if (session != _session) {
      return;
    }
    final reason = adapter.failureReason;
    if (reason != null) {
      throw BluetoothException(reason: reason);
    }
    _wanted = vehicle;
    _lifecycleChanges = _lifecycle.changes.listen(_onLifecycle);
    _garageChanges ??= _garage.changes.listen(_onGarage);
    _liveDetected = null;
    _useVehicle(vehicle: vehicle);
    _failures = 0;
    _aggregate = const VehicleTelemetry();
    _adapterStatus = adapter;
    _publish(value: VehicleLinkStatus.connecting);
    final first = _firstAttempt = Completer<void>();
    _adapter = _ble.statusStream.listen(
      (status) => _onAdapter(session: session, status: status),
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Bluetooth adapter status failed',
        error: error,
        stackTrace: stack,
        name: logName,
      ),
    );
    _music = _nowPlaying.watch().listen(
      _onTrack,
      onError: (Object error, StackTrace stack) => AppLogger.warning(
        'Now playing failed',
        error: error,
        stackTrace: stack,
        name: logName,
      ),
    );
    _messages = _messageCounts.changes.listen(_onMessageCounts);
    _dial(session: session);
    await first.future;
  }

  void _onLifecycle(AppLifecycleStatus state) {
    if (_wanted == null) {
      return;
    }
    if (state == AppLifecycleStatus.paused && _ios) {
      if (_waitingForPeripheral) {
        _watchdog?.cancel();
      }
      if (_redial?.isActive ?? false) {
        _dial(session: _session);
      }
    }
    if (state == AppLifecycleStatus.resumed) {
      if (_waitingForPeripheral && _ios) {
        _armWatchdog(session: _session, attempt: _attempt);
      }
      if (_redial?.isActive ?? false) {
        _dial(session: _session);
      }
    }
  }

  @override
  Future<void> disconnect() async {
    final session = ++_session;
    _wanted = null;
    _redial?.cancel();
    _redial = null;
    _settleFirstAttempt();
    final adapter = _adapter?.cancel();
    _adapter = null;
    final music = _music?.cancel();
    _music = null;
    final messages = _messages?.cancel();
    _messages = null;
    _track = null;
    _media = null;
    _sentSocial = null;
    _musicSync.reset();
    final lifecycle = _lifecycleChanges?.cancel();
    _lifecycleChanges = null;
    await _sendGoodbye();
    await Future.wait([
      _ignoreErrors(lifecycle),
      _ignoreErrors(adapter),
      _ignoreErrors(music),
      _ignoreErrors(messages),
      _closeAttempt(),
    ]);
    if (session != _session) {
      return;
    }
    _publish(value: VehicleLinkStatus.disconnected);
  }

  @override
  Future<bool> startFindMe() async {
    if (_writer == null) {
      throw const BluetoothException(
        reason: BluetoothFailureReason.connectionFailed,
      );
    }
    if (!_model.capabilities.findMe) {
      return false;
    }
    _findMeLeft = StatusFrames.findMeFrameCount;
    await sendStatus();
    return true;
  }

  @override
  void pauseCycle({required Duration maxPause}) {
    _paused = true;
    _pauseGuard?.cancel();
    _pauseGuard = Timer(maxPause, resumeCycle);
  }

  @override
  void resumeCycle() {
    _pauseGuard?.cancel();
    _pauseGuard = null;
    if (!_paused) {
      return;
    }
    _paused = false;
    _sentLineOne = null;
    _sentLineTwo = null;
    if (_writer != null) {
      unawaited(_resumeText());
    }
  }

  Future<void> _resumeText() async {
    try {
      await _sendDisplayText(force: true, rider: true);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display text resume failed',
        error: error,
        stackTrace: stack,
        name: logName,
      );
    }
  }

  Future<void> _sendGoodbye() async {
    final writer = _writer;
    if (writer == null || !_model.capabilities.disconnectFrame) {
      return;
    }
    _cyclic?.cancel();
    _cyclic = null;
    final channel = _channel;
    try {
      await _lock
          .synchronized(
            () => _writeReady(
              channel: channel,
              frame: StatusFrames.disconnect(model: _model),
            ),
          )
          .timeout(goodbyeTimeout);
    } on Object catch (error) {
      AppLogger.debug('Disconnect frame not sent: $error', name: logName);
    }
  }

  @override
  Future<void> redialNow() async {
    if (_wanted == null || !(_redial?.isActive ?? false)) {
      return;
    }
    _failures = 0;
    _dial(session: _session);
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    await disconnect();
    await _ignoreErrors(_garageChanges?.cancel());
    _garageChanges = null;
    await Future.wait([
      _statuses.close(),
      _updates.close(),
      _inbound.close(),
      _models.close(),
      _readies.close(),
    ]);
  }

  @override
  Future<void> send({required List<int> frame}) {
    final channel = _channel;
    return _lock.synchronized(
      () => _writeReady(channel: channel, frame: frame),
    );
  }

  @override
  Future<void> sendAll({
    required List<List<int>> frames,
    Duration gap = Duration.zero,
  }) {
    final channel = _channel;
    return _lock.synchronized(() async {
      for (var i = 0; i < frames.length; i++) {
        if (i > 0 && gap > Duration.zero) {
          await Future<void>.delayed(gap);
        }
        await _writeReady(channel: channel, frame: frames[i]);
      }
    });
  }

  @override
  Future<void> sendStatus({int times = 1, Duration gap = Duration.zero}) {
    final channel = _channel;
    return _lock.synchronized(() async {
      for (var i = 0; i < times; i++) {
        if (i > 0 && gap > Duration.zero) {
          await Future<void>.delayed(gap);
        }
        await _writeReady(channel: channel, frame: await _statusFrame());
      }
    });
  }

  @override
  Future<void> reloadVehicle() async {
    final stored = _pairedStore.read();
    final wanted = _wanted;
    if (stored == null) {
      if (wanted == null) {
        _vehicle = null;
        _liveDetected = null;
        _legacyFirmware = false;
        _resolve();
      }
      return;
    }
    if (wanted != null && wanted.address != stored.address) {
      return;
    }
    if (wanted != null) {
      _wanted = stored;
    }
    if (_vehicle?.address != stored.address) {
      _liveDetected = null;
    }
    _useVehicle(vehicle: stored);
  }

  @override
  Future<void> sendDisplayText() async {
    if (_writer == null) {
      throw const BluetoothException(
        reason: BluetoothFailureReason.connectionFailed,
      );
    }
    _textHeldUntil = null;
    await _sendDisplayText(force: true, rider: true);
  }

  @override
  Future<void> sendHeldText({
    required List<int> frame,
    required Duration hold,
  }) async {
    final until = _clock().add(hold);
    _textHeldUntil = until;
    final channel = _channel;
    try {
      await _lock.synchronized(() async {
        await _writeReady(channel: channel, frame: frame);
        _sentLineOne = null;
        _sentLineTwo = null;
      });
    } on Object {
      if (_textHeldUntil == until) {
        _textHeldUntil = null;
      }
      rethrow;
    }
  }

  @override
  bool get held => _textHeld;

  bool get _textHeld {
    final until = _textHeldUntil;
    return until != null && _clock().isBefore(until);
  }

  void _useVehicle({required PairedVehicle vehicle}) {
    _vehicle = vehicle;
    _legacyFirmware = FrameCrypto.raiderLegacyFirmware(
      name: vehicle.advertisedName,
    );
    _resolve();
  }

  void _resolve() {
    final vehicle = _vehicle;
    final next = VehicleModel.resolve(
      picked: vehicle?.picked,
      detected: _liveDetected ?? vehicle?.detectedModel,
    );
    if (next != _model) {
      _model = next;
      _models.add(next);
    }
  }

  void _onAdapter({required int session, required BleStatus status}) {
    if (session != _session || status == BleStatus.unknown) {
      return;
    }
    final wasReady = _adapterStatus == BleStatus.ready;
    _adapterStatus = status;
    if (status != BleStatus.ready) {
      _redial?.cancel();
      _redial = null;
      _attempt++;
      unawaited(_closeAttempt());
      _publish(value: VehicleLinkStatus.connecting);
      _settleFirstAttempt();
      return;
    }
    if (!wasReady) {
      _failures = 0;
      _dial(session: session);
    }
  }

  bool get _ios => defaultTargetPlatform == TargetPlatform.iOS;

  void _armWatchdog({required int session, required int attempt}) {
    _watchdog?.cancel();
    _watchdog = Timer(
      _setupTimeout,
      () => _onAttemptFailed(session: session, attempt: attempt),
    );
  }

  void _dial({required int session}) {
    final vehicle = _wanted;
    if (session != _session ||
        vehicle == null ||
        _dialing ||
        _adapterStatus != BleStatus.ready) {
      return;
    }
    _redial?.cancel();
    _redial = null;
    _dialing = true;
    final attempt = ++_attempt;
    var linked = false;
    _publish(value: VehicleLinkStatus.connecting);
    _waitingForPeripheral = true;
    if (!_ios || _lifecycle.current != AppLifecycleStatus.paused) {
      _armWatchdog(session: session, attempt: attempt);
    }
    Stream<ConnectionStateUpdate> open() => _ble.connectToDevice(
      id: vehicle.address,
      connectionTimeout: _ios ? null : _setupTimeout,
    );
    final closing = _closing;
    try {
      final updates = closing == null
          ? open()
          : Stream.fromFuture(
              closing.timeout(closeTimeout, onTimeout: () {}),
            ).asyncExpand((_) => open());
      _connection = updates.listen(
        (update) {
          if (session != _session || attempt != _attempt) {
            return;
          }
          switch (update.connectionState) {
            case DeviceConnectionState.connected when !linked:
              linked = true;
              _waitingForPeripheral = false;
              if (_ios) {
                _armWatchdog(session: session, attempt: attempt);
              }
              unawaited(
                _setup(
                  address: vehicle.address,
                  session: session,
                  attempt: attempt,
                ),
              );
            case DeviceConnectionState.disconnected:
              _onAttemptFailed(
                session: session,
                attempt: attempt,
                dropped: true,
              );
            case DeviceConnectionState.connected ||
                DeviceConnectionState.connecting ||
                DeviceConnectionState.disconnecting:
              break;
          }
        },
        onError: (Object _) =>
            _onAttemptFailed(session: session, attempt: attempt),
        onDone: () => _onAttemptFailed(session: session, attempt: attempt),
      );
    } on Object {
      _onAttemptFailed(session: session, attempt: attempt);
    }
  }

  Future<void> _setup({
    required String address,
    required int session,
    required int attempt,
  }) async {
    bool current() => session == _session && attempt == _attempt;
    try {
      final mtu = _model.mtu;
      if (mtu != null && defaultTargetPlatform == TargetPlatform.android) {
        try {
          await _ble.requestMtu(deviceId: address, mtu: mtu);
        } on Object {
          if (!current()) {
            return;
          }
        }
      }
      if (!current()) {
        return;
      }
      await _ble.discoverAllServices(address);
      final service = SmartXonnectProtocol.clusterService(
        services: await _ble.getDiscoveredServices(address),
      );
      if (!current()) {
        return;
      }
      final writer = service?.characteristics
          .where(
            (characteristic) =>
                SmartXonnectProtocol.sameId(
                  a: characteristic.id,
                  b: SmartXonnectProtocol.write,
                ) &&
                (characteristic.isWritableWithResponse ||
                    characteristic.isWritableWithoutResponse),
          )
          .firstOrNull;
      if (writer == null) {
        await _clearCache(address: address);
        _onAttemptFailed(session: session, attempt: attempt);
        return;
      }
      final notify = service?.characteristics
          .where(
            (characteristic) =>
                SmartXonnectProtocol.sameId(
                  a: characteristic.id,
                  b: SmartXonnectProtocol.notify,
                ) &&
                (characteristic.isNotifiable || characteristic.isIndicatable),
          )
          .firstOrNull;
      var ready = false;
      _notifications = notify?.subscribe().listen(
        (bytes) {
          if (ready && current()) {
            _onInbound(raw: bytes);
          }
        },
        onError: (Object error, StackTrace stack) {
          AppLogger.warning(
            'Display notifications failed',
            error: error,
            stackTrace: stack,
            name: logName,
          );
          _onAttemptFailed(session: session, attempt: attempt);
        },
      );
      final probe = await _statusFrame();
      await _lock.synchronized(() => _write(writer: writer, frame: probe));
      if (!current()) {
        return;
      }
      ready = true;
      _writer = writer;
      _channel++;
      _sentLineOne = null;
      _sentLineTwo = null;
      _sentSocial = null;
      _musicSync.reset();
      _watchdog?.cancel();
      _watchdog = null;
      _failures = 0;
      _dialing = false;
      _publish(value: VehicleLinkStatus.connected);
      _settleFirstAttempt();
      unawaited(_onReady(session: session, attempt: attempt));
    } on Object {
      _onAttemptFailed(session: session, attempt: attempt);
    }
  }

  Future<void> _onReady({required int session, required int attempt}) async {
    bool current() => session == _session && attempt == _attempt;
    try {
      await _sendDisplayText(force: true, rider: true);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display text failed on connect',
        error: error,
        stackTrace: stack,
      );
    }
    if (!current()) {
      return;
    }
    var writing = false;
    var missed = 0;
    _cyclic = Timer.periodic(_interval, (_) async {
      if (writing || _paused || !current()) {
        return;
      }
      writing = true;
      try {
        final frame = await _statusFrame();
        await send(frame: frame);
        missed = 0;
      } on Object catch (error, stack) {
        writing = false;
        if (!current()) {
          return;
        }
        missed++;
        if (missed >= maxStatusFailures) {
          _onAttemptFailed(session: session, attempt: attempt);
          return;
        }
        AppLogger.warning(
          'Status frame not sent',
          error: error,
          stackTrace: stack,
          name: logName,
        );
        return;
      }
      _musicPage++;
      try {
        if (!current()) {
          return;
        }
        await _sendDisplayText(force: false, rider: false);
      } on Object catch (error, stack) {
        AppLogger.warning(
          'Display text refresh failed',
          error: error,
          stackTrace: stack,
        );
      } finally {
        writing = false;
      }
    });
    final model = _model;
    _readies.add(model);
    for (final task in List.of(_readyTasks)) {
      if (!current()) {
        return;
      }
      try {
        await task.onReady(link: this, model: model).timeout(_readyTaskTimeout);
      } on Object catch (error, stack) {
        AppLogger.warning(
          'Vehicle ready task failed',
          error: error,
          stackTrace: stack,
        );
      }
    }
  }

  void _onTrack(NowPlaying? next) {
    final track = next != null && next.shown ? next : null;
    final media = next != null && next.title.trim().isNotEmpty ? next : null;
    if (track == _track && media == _media) {
      return;
    }
    final textChanged = !(track?.sameText(other: _track) ?? _track == null);
    _track = track;
    _media = media;
    _mediaAt = _clock();
    if (textChanged) {
      _musicPage = 0;
    }
    if (_writer != null) {
      unawaited(_refreshText());
    }
  }

  void _onMessageCounts(MessageCounts counts) {
    if (_writer != null) {
      unawaited(_refreshText());
    }
  }

  Future<void> _refreshText() async {
    try {
      await _sendDisplayText(force: false, rider: false);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display text refresh failed',
        error: error,
        stackTrace: stack,
      );
    }
  }

  void _onInbound({required List<int> raw}) {
    try {
      _processInbound(raw: raw);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Inbound frame ignored',
        error: error,
        stackTrace: stack,
        name: logName,
      );
    }
  }

  void _processInbound({required List<int> raw}) {
    final picked = _vehicle?.picked;
    final frame = picked == null
        ? raw
        : FrameCrypto.decode(
            model: picked,
            frame: raw,
            legacyFirmware: _legacyFirmware,
          );
    _detect(frame: frame);
    _inbound.add(frame);
    final next = TelemetryFrames.merge(
      current: _aggregate,
      frame: frame,
      model: _model,
    );
    if (identical(next, _aggregate)) {
      return;
    }
    if (next.fuelLevel case final level? when level != _aggregate.fuelLevel) {
      AppLogger.debug(
        'Fuel byte 0x${level.toRadixString(16).padLeft(2, '0')}, '
        'bars ${next.fuelGauge(model: _model) ?? 'none'}',
        name: logName,
      );
    }
    _fresh = TelemetryFrames.merge(
      current: _fresh,
      frame: frame,
      model: _model,
    );
    final address = _vehicle?.address;
    final range = _rideRange.update(
      bike: address,
      telemetry: _fresh,
      model: _model,
      profile: _profile(),
      now: _clock(),
    );
    final anchor = range.anchor;
    if (address != null && anchor != null) {
      unawaited(_saveAnchor(address: address, anchor: anchor));
    }
    final updated = next.copyWith(rangeEstimate: range.estimate);
    if (updated != _aggregate) {
      _aggregate = updated;
      _updates.add(updated);
    }
  }

  void _onGarage(Garage garage) =>
      _rideRange.adopt(bike: _vehicle?.address, profile: _profile());

  Future<void> _saveAnchor({
    required String address,
    required FuelAnchor anchor,
  }) async {
    try {
      await _garage.setFuelAnchor(
        address: address,
        odometerTenths: anchor.odometerTenths,
        litres: anchor.litres,
      );
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Fuel anchor was not saved',
        error: error,
        stackTrace: stack,
        name: logName,
      );
    }
  }

  void _detect({required List<int> frame}) {
    final found = VehicleModel.detect(frame: frame);
    final vehicle = _vehicle;
    final picked = vehicle?.picked;
    if (found == null ||
        found == _liveDetected ||
        picked != null && !picked.isNtorq) {
      return;
    }
    _liveDetected = found;
    _resolve();
    if (vehicle == null ||
        picked != null ||
        found.family != VehicleFamily.smartXonnect ||
        vehicle.model == found) {
      return;
    }
    final latest =
        _garage.current.bikes
            .where((bike) => bike.address == vehicle.address)
            .firstOrNull
            ?.paired ??
        vehicle;
    if (latest.picked != null) {
      return;
    }
    final saved = latest.copyWith(model: found, detected: true);
    _vehicle = saved;
    unawaited(_persist(vehicle: saved));
  }

  Future<void> _persist({required PairedVehicle vehicle}) async {
    try {
      await _pairedStore.save(vehicle: vehicle);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Detected model was not saved',
        error: error,
        stackTrace: stack,
      );
    }
  }

  VehicleDisplaySettings _settings() {
    try {
      return _displaySettings.read();
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Display settings unreadable',
        error: error,
        stackTrace: stack,
      );
      return const VehicleDisplaySettings();
    }
  }

  VehicleProfile _profile() {
    final address = _vehicle?.address ?? _wanted?.address;
    final garage = _garage.current;
    final bike = address == null
        ? garage.selected
        : garage.bikes.where((bike) => bike.address == address).firstOrNull;
    return bike?.profile ?? const VehicleProfile();
  }

  Future<List<int>> _statusFrame() async {
    final settings = _settings();
    final read = await _phoneStatus.read().timeout(
      _phoneStatusTimeout,
      onTimeout: () {
        AppLogger.warning('Phone status read timed out', name: logName);
        return _phone;
      },
    );
    _phone = settings.messageCounts ? read : read.copyWith(unreadMessages: 0);
    final findMe = _findMeLeft > 0;
    if (findMe) {
      _findMeLeft--;
    }
    return StatusFrames.encode(
      model: _model,
      phone: _phone,
      now: _clock(),
      overspeedKmh: settings.overspeedKmh,
      temperatureC: _ambient.current.temperatureC ?? 0,
      findMe: findMe,
    );
  }

  Future<void> _sendDisplayText({required bool force, required bool rider}) {
    final channel = _channel;
    return _lock.synchronized(() async {
      if (channel != _channel || _paused) {
        return;
      }
      await _writeDisplayText(channel: channel, force: force, rider: rider);
    });
  }

  Future<void> _writeDisplayText({
    required int channel,
    required bool force,
    required bool rider,
  }) async {
    final settings = _settings();
    if (rider && settings.riderName.trim().isNotEmpty) {
      await _writeReady(
        channel: channel,
        frame: TextFrames.riderName(name: settings.riderName),
      );
    }
    if (_navigation.active || _calls.onScreen) {
      _sentLineOne = null;
      _sentLineTwo = null;
      _musicSync.reset();
      return;
    }
    await _writeSocial(
      channel: channel,
      enabled: settings.messageCounts,
      force: force,
    );
    if (_textHeld) {
      _sentLineOne = null;
      _sentLineTwo = null;
      _musicSync.reset();
      return;
    }
    final nativeMusic =
        settings.nativeMusic && _model.capabilities.musicLayout.supported;
    final artistOwnsLineTwo =
        nativeMusic &&
        (_media?.playing ?? false) &&
        MusicScreenRules.artistOwnsLineTwo(
          model: _model,
          pin: settings.pinnedDisplay,
        );
    final range = RangeEstimator.estimate(
      telemetry: _aggregate,
      model: _model,
      profile: _profile(),
    );
    final values = DisplayTemplateValues.build(
      settings: settings,
      telemetry: _aggregate,
      phone: _phone,
      model: _model,
      now: _clock(),
      ambient: _ambient.current,
      range: range,
      track: _track,
      social: settings.messageCounts
          ? _messageCounts.current.social
          : const SocialCounts(),
    );
    String? render(String template) => template.trim().isEmpty
        ? null
        : TextFrames.displayText(
            value: DisplayTemplate.render(template: template, values: values),
          );
    final track = _track;
    final pin = settings.pinnedDisplay;
    final lineOne = track == null || pin == DisplayPin.music || nativeMusic
        ? render(settings.lineOne)
        : MusicLine.page(
            track: track,
            width: TextFrames.lineOneWidth(model: _model),
            index: _musicPage,
          );
    final pinned = nativeMusic && pin == DisplayPin.music
        ? null
        : PinnedDisplayText.of(
            pin: pin,
            values: values,
            track: track,
            page: _musicPage,
          );
    final lineTwo =
        pinned ??
        DisplayTemplateValues.rangeText(range: range) ??
        render(settings.lineTwo);

    if ((lineOne != null || _sentLineOne != null) &&
        (force || lineOne != _sentLineOne)) {
      await _writeReady(
        channel: channel,
        frame: TextFrames.lineOne(value: lineOne ?? '', model: _model),
      );
      _sentLineOne = lineOne;
    }
    if (_navigation.active || _calls.onScreen || _textHeld) {
      _sentLineTwo = null;
      _musicSync.reset();
      return;
    }
    await _writeMusic(
      channel: channel,
      nativeMusic: nativeMusic,
      artist: artistOwnsLineTwo,
      force: force,
    );
    if (artistOwnsLineTwo) {
      _sentLineTwo = null;
      return;
    }
    final marked = RideMarker.append(
      line: lineTwo ?? '',
      activity: _rideActivity.current,
      max: FrameBuilder.textMax,
    );
    final nextTwo = marked.isEmpty ? null : marked;
    if ((nextTwo != null || _sentLineTwo != null) &&
        (force || nextTwo != _sentLineTwo || pinned != null)) {
      await _writeReady(
        channel: channel,
        frame: TextFrames.lineTwo(value: nextTwo ?? ''),
      );
      _sentLineTwo = nextTwo;
    }
  }

  Future<void> _writeSocial({
    required int channel,
    required bool enabled,
    required bool force,
  }) async {
    if (!_model.capabilities.socialFrame) {
      _sentSocial = null;
      return;
    }
    final SocialCounts next;
    if (enabled) {
      next = _messageCounts.current.social;
    } else if (_sentSocial != null) {
      next = const SocialCounts();
    } else {
      return;
    }
    if (!force && next == _sentSocial) {
      return;
    }
    final frame = SocialFrames.encode(model: _model, counts: next);
    if (frame == null) {
      return;
    }
    await _writeReady(channel: channel, frame: frame);
    _sentSocial = enabled ? next : null;
  }

  Future<void> _writeMusic({
    required int channel,
    required bool nativeMusic,
    required bool artist,
    required bool force,
  }) async {
    final media = _media;
    final frames = _musicSync.frames(
      model: _model,
      media: nativeMusic ? media : null,
      observedAt: _mediaAt ?? _clock(),
      now: _clock(),
      artist: artist,
      force: force,
    );
    for (final frame in frames) {
      await _writeReady(channel: channel, frame: frame);
    }
  }

  Future<void> _writeReady({
    required int channel,
    required List<int> frame,
  }) async {
    final writer = _writer;
    if (writer == null || channel != _channel) {
      throw const BluetoothException(
        reason: BluetoothFailureReason.connectionFailed,
      );
    }
    await _write(writer: writer, frame: frame);
  }

  Future<void> _write({
    required Characteristic writer,
    required List<int> frame,
  }) async {
    final picked = _vehicle?.picked;
    final wire = picked == null
        ? frame
        : FrameCrypto.encode(
            model: picked,
            frame: frame,
            legacyFirmware: _legacyFirmware,
          );
    try {
      await writer
          .write(wire, withResponse: writer.isWritableWithResponse)
          .timeout(
            _writeTimeout ?? (_ios ? iosWriteTimeout : defaultWriteTimeout),
          );
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw BluetoothException(
        reason: BluetoothFailureReason.connectionFailed,
        cause: error,
      );
    }
  }

  void _onAttemptFailed({
    required int session,
    required int attempt,
    bool dropped = false,
  }) {
    if (session != _session || attempt != _attempt) {
      return;
    }
    _attempt++;
    _failures++;
    unawaited(_closeAttempt());
    _settleFirstAttempt();
    if (_wanted == null) {
      _publish(value: VehicleLinkStatus.disconnected);
      return;
    }
    _publish(value: VehicleLinkStatus.connecting);
    _redial?.cancel();
    if (_ios &&
        dropped &&
        _failures == 1 &&
        _lifecycle.current == AppLifecycleStatus.paused) {
      _dial(session: session);
      return;
    }
    _redial = Timer(
      _failures <= 1
          ? _firstRetry
          : _retry * (1 << (_failures - 2).clamp(0, 3)),
      () => _dial(session: session),
    );
  }

  Future<void> _clearCache({required String address}) async {
    try {
      await _ble.clearGattCache(address);
    } on Object catch (error) {
      AppLogger.debug('GATT cache not cleared: $error', name: logName);
    }
  }

  Future<void> _closeAttempt() async {
    _dialing = false;
    _waitingForPeripheral = false;
    _writer = null;
    _rideRange.suspend();
    _fresh = const VehicleTelemetry();
    if (_aggregate.rangeEstimate != null) {
      _aggregate = _aggregate.copyWith(rangeEstimate: null);
      _updates.add(_aggregate);
    }
    _channel++;
    _watchdog?.cancel();
    _watchdog = null;
    _cyclic?.cancel();
    _cyclic = null;
    _pauseGuard?.cancel();
    _pauseGuard = null;
    _paused = false;
    _findMeLeft = 0;
    _sentSocial = null;
    _musicSync.reset();
    final notifications = _notifications?.cancel();
    final connection = _connection?.cancel();
    _notifications = null;
    _connection = null;
    final done = Future.wait([
      _ignoreErrors(notifications),
      _ignoreErrors(connection),
    ]).then<void>((_) {});
    if (connection != null) {
      _closing = done;
    }
    await done;
    if (identical(_closing, done)) {
      _closing = null;
    }
  }

  Future<void> _ignoreErrors(Future<void>? pending) async {
    try {
      await pending;
    } on Object catch (error) {
      AppLogger.debug('Bluetooth cancel failed: $error', name: logName);
    }
  }

  void _settleFirstAttempt() {
    final first = _firstAttempt;
    _firstAttempt = null;
    if (first != null && !first.isCompleted) {
      first.complete();
    }
  }

  void _publish({required VehicleLinkStatus value}) {
    if (_status == value) {
      return;
    }
    _status = value;
    _statuses.add(value);
  }
}
