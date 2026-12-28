import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:injectable/injectable.dart';

import '../../logger/domain/logger_service.dart';
import 'helpers/fcm_background_handler.dart';
import 'helpers/notification_display_helper.dart';
import 'notification_preferences.dart';
import 'notification_tap_router.dart';
import 'push/push_messaging_client.dart';
import 'push_token_sync.dart';

@lazySingleton
class NotificationService {
  NotificationService({
    required IPushMessagingClient push,
    required NotificationPreferences settings,
    required NotificationDisplayHelper display,
    required NotificationTapRouter taps,
    required PushTokenSync tokens,
    required ILoggerService logger,
  }) : _push = push,
       _settings = settings,
       _display = display,
       _taps = taps,
       _tokens = tokens,
       _logger = logger;

  final IPushMessagingClient _push;
  final NotificationPreferences _settings;
  final NotificationDisplayHelper _display;
  final NotificationTapRouter _taps;
  final PushTokenSync _tokens;
  final ILoggerService _logger;

  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  bool _initialized = false;
  Future<void>? _initializing;

  bool get areNotificationsEnabled => _settings.areEnabled;

  Future<void> initialize() {
    if (_initialized) {
      return Future<void>.value();
    }
    return _initializing ??= _initialize().whenComplete(() {
      _initializing = null;
    });
  }

  Future<void> _initialize() async {
    try {
      await _display.initialize();
      await _startTaps();
      _push.registerBackgroundHandler(handler: FcmBackgroundHandler.handle);
      _foreground = _push.onMessage.listen(_onForegroundMessage);
      _opened = _push.onMessageOpenedApp.listen(_onMessageOpened);
      _tokens.start();
      await _rememberInitialMessage();
      _initialized = true;
    } catch (_) {
      await dispose();
      rethrow;
    }
    _logger.info('NotificationService initialized.');
  }

  Future<void> _startTaps() async {
    try {
      await _taps.start();
    } catch (e, s) {
      _logger.error(
        'Notification tap routing unavailable',
        error: e,
        stackTrace: s,
      );
    }
  }

  Future<void> _rememberInitialMessage() async {
    try {
      final message = await _push.getInitialMessage();
      if (message != null) {
        _taps.rememberLaunchPayload(payload: message.data);
      }
    } catch (e, s) {
      _logger.error(
        'Could not read the launch notification',
        error: e,
        stackTrace: s,
      );
    }
  }

  @disposeMethod
  Future<void> dispose() async {
    _initialized = false;
    await _foreground?.cancel();
    _foreground = null;
    await _opened?.cancel();
    _opened = null;
    _taps.dispose();
    await _tokens.dispose();
  }

  Future<void> toggleNotifications({required bool isEnabled}) async {
    await _settings.setEnabled(value: isEnabled);
    if (isEnabled) {
      await _tokens.sync();
      return;
    }
    await _tokens.unregisterAndDelete();
    await _display.cancelAll();
  }

  Future<void> showNotification({
    required RemoteMessage message,
    bool force = false,
  }) {
    if (!force && !areNotificationsEnabled) {
      return Future<void>.value();
    }
    return _display.showRemoteMessage(message: message);
  }

  Future<void> cancelNotification({required int id}) => _display.cancel(id: id);

  Future<void> cancelAllNotifications() => _display.cancelAll();

  Future<void> _onForegroundMessage(RemoteMessage message) =>
      showNotification(message: message);

  Future<void> _onMessageOpened(RemoteMessage message) =>
      _taps.openFromPayload(payload: message.data);
}
