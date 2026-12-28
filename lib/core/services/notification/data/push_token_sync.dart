import 'dart:async';

import 'package:injectable/injectable.dart';

import '../../../generic/data/async_lock.dart';
import '../../../session/session.dart';
import '../../logger/domain/logger_service.dart';
import '../domain/push_token_repository.dart';
import 'notification_preferences.dart';
import 'push/push_messaging_client.dart';

@lazySingleton
class PushTokenSync {
  PushTokenSync({
    required IPushMessagingClient push,
    required IPushTokenRepository tokens,
    required ISessionManager session,
    required NotificationPreferences settings,
    required ILoggerService logger,
  }) : _push = push,
       _tokens = tokens,
       _session = session,
       _settings = settings,
       _logger = logger;

  final IPushMessagingClient _push;
  final IPushTokenRepository _tokens;
  final ISessionManager _session;
  final NotificationPreferences _settings;
  final ILoggerService _logger;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  final AsyncLock _lock = AsyncLock();

  Future<void>? _inFlight;
  int _inFlightGeneration = -1;

  String? _registeredToken;
  int _generation = 0;
  bool _started = false;
  bool _hookRegistered = false;

  void start() {
    if (_started) {
      return;
    }
    _started = true;
    _subscriptions
      ..add(_session.statusStream.listen(_onSessionStatus))
      ..add(_push.onTokenRefresh.listen(_onTokenRefresh));
    if (!_hookRegistered) {
      _hookRegistered = true;
      _session.registerLogoutHook(hook: unregisterAndDelete);
    }
  }

  Future<void> dispose() async {
    _started = false;
    final subscriptions = List.of(_subscriptions);
    _subscriptions.clear();
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
  }

  Future<void> sync() {
    final generation = _generation;
    final running = _inFlight;
    if (running != null && _inFlightGeneration == generation) {
      return running;
    }
    _inFlightGeneration = generation;
    late final Future<void> run;
    run = _lock.synchronized(() => _sync(generation: generation)).whenComplete(
      () {
        if (identical(_inFlight, run)) {
          _inFlight = null;
        }
      },
    );
    return _inFlight = run;
  }

  Future<void> unregisterAndDelete() {
    _generation++;
    return _lock.synchronized(_unregisterAndDelete);
  }

  bool get _shouldRegister =>
      _session.status == SessionStatus.authenticated && _settings.areEnabled;

  Future<void> _unregisterAndDelete() async {
    try {
      final token = _registeredToken ?? await _push.getToken();
      if (token != null) {
        try {
          await _unregister(token: token);
        } catch (e, s) {
          _logger.error(
            'Failed to unregister push token',
            error: e,
            stackTrace: s,
          );
        }
      }
      await _push.deleteToken();
    } catch (e, s) {
      _logger.error('Failed to delete push token', error: e, stackTrace: s);
    } finally {
      _registeredToken = null;
    }
  }

  Future<void> _unregister({required String token}) async {
    var succeeded = false;
    try {
      final result = await _tokens.unregister(token: token);
      result.fold(
        (failure) =>
            _logger.error('Push token unregistration failed: ${failure.type}'),
        (_) => succeeded = true,
      );
    } catch (e, s) {
      _logger.error(
        'Push token unregistration failed',
        error: e,
        stackTrace: s,
      );
    }
    if (!succeeded) {
      await _settings.setPendingUnregisterToken(value: token);
    } else if (_settings.pendingUnregisterToken == token) {
      await _settings.setPendingUnregisterToken(value: null);
    }
  }

  Future<void> _replayPendingUnregister() async {
    final pending = _settings.pendingUnregisterToken;
    if (pending == null || _session.status != SessionStatus.authenticated) {
      return;
    }
    try {
      final result = await _tokens.unregister(token: pending);
      if (result.isRight()) {
        await _settings.setPendingUnregisterToken(value: null);
      }
    } catch (e, s) {
      _logger.error(
        'Pending push token unregistration failed',
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<void> _sync({required int generation}) async {
    await _replayPendingUnregister();
    if (generation != _generation || !_shouldRegister) {
      return;
    }
    try {
      final token = await _push.getToken();
      if (token != null && token != _registeredToken) {
        await _register(token: token);
      }
    } catch (e, s) {
      _logger.error('Failed to obtain push token', error: e, stackTrace: s);
    }
  }

  Future<void> _onSessionStatus(SessionStatus status) async {
    if (status == SessionStatus.authenticated) {
      await sync();
    }
  }

  Future<void> _onTokenRefresh(String token) {
    final generation = _generation;
    return _lock.synchronized(() async {
      if (generation == _generation && _shouldRegister) {
        await _register(token: token);
      }
    });
  }

  Future<void> _register({required String token}) async {
    final result = await _tokens.register(token: token);
    result.fold(
      (failure) =>
          _logger.error('Push token registration failed: ${failure.type}'),
      (_) => _registeredToken = token,
    );
  }
}
