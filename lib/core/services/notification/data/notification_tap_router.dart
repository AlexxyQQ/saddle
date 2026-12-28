import 'dart:async';
import 'dart:convert';
import 'dart:isolate';
import 'dart:ui';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';

import '../../logger/domain/logger_service.dart';
import '../../navigation/presentation/navigation_service.dart';
import '../domain/notification_launch.dart';
import 'notification_route_allowlist.dart';

@lazySingleton
class NotificationTapRouter implements INotificationLaunch {
  NotificationTapRouter({
    required AwesomeNotifications awesome,
    required NavigationService navigation,
    required NotificationRouteAllowlist routes,
    required ILoggerService logger,
  }) : _awesome = awesome,
       _navigation = navigation,
       _routes = routes,
       _logger = logger;

  final AwesomeNotifications _awesome;
  final NavigationService _navigation;
  final NotificationRouteAllowlist _routes;
  final ILoggerService _logger;

  static const String _portName = 'saddle.notification_actions';
  static const Duration _initialActionTimeout = Duration(seconds: 2);

  ReceivePort? _actions;
  String? _pendingLaunchPath;

  Future<void> start() async {
    if (_actions != null) {
      return;
    }
    ReceivedAction? initial;
    try {
      initial = await _awesome
          .getInitialNotificationAction(removeFromActionEvents: true)
          .timeout(_initialActionTimeout);
    } on TimeoutException {
      _logger.warning(
        'Timed out waiting for initial notification action; continuing startup',
      );
    }
    _pendingLaunchPath = initial == null
        ? null
        : _resolvePath(payload: parsePayload(initial.payload));

    final actions = ReceivePort();
    IsolateNameServer.removePortNameMapping(_portName);
    if (!IsolateNameServer.registerPortWithName(actions.sendPort, _portName)) {
      actions.close();
      throw StateError('Notification listener already registered');
    }
    _actions = actions;
    actions.listen(_onActionMessage);
    try {
      final listening = await _awesome.setListeners(
        onActionReceivedMethod: _onActionReceived,
      );
      if (!listening) {
        throw StateError('Notification listener setup failed');
      }
    } catch (_) {
      if (identical(_actions, actions)) {
        dispose();
      }
      rethrow;
    }
  }

  void dispose() {
    final actions = _actions;
    if (actions == null) {
      return;
    }
    _actions = null;
    IsolateNameServer.removePortNameMapping(_portName);
    actions.close();
  }

  @override
  Future<void> openPendingLaunchDestination() async {
    final path = _pendingLaunchPath;
    if (path == null) {
      return;
    }
    if (await _open(path: path) && _pendingLaunchPath == path) {
      _pendingLaunchPath = null;
    }
  }

  void rememberLaunchPayload({required Map<String, dynamic> payload}) {
    _pendingLaunchPath ??= _resolvePath(payload: payload);
  }

  Future<void> openFromPayload({required Map<String, dynamic> payload}) async {
    final path = _resolvePath(payload: payload);
    if (path != null) {
      await _open(path: path);
    }
  }

  @visibleForTesting
  static Map<String, dynamic> parsePayload(Map<String, String?>? payload) {
    return (payload ?? const <String, String?>{}).map((key, value) {
      if (value != null && (value.startsWith('{') || value.startsWith('['))) {
        try {
          return MapEntry(key, jsonDecode(value));
        } on FormatException {
          return MapEntry(key, value);
        }
      }
      return MapEntry(key, value);
    });
  }

  @pragma('vm:entry-point')
  static Future<void> _onActionReceived(ReceivedAction action) async {
    final listener = IsolateNameServer.lookupPortByName(_portName);
    if (listener == null) {
      return;
    }
    final reply = ReceivePort();
    try {
      listener.send(<String, Object?>{
        'payload': action.payload,
        'id': action.id,
        'buttonKey': action.buttonKeyPressed,
        'reply': reply.sendPort,
      });
      await reply.first.timeout(const Duration(seconds: 1), onTimeout: () {});
    } finally {
      reply.close();
    }
  }

  void _onActionMessage(Object? message) {
    SendPort? reply;
    try {
      final data = message! as Map<Object?, Object?>;
      reply = data['reply'] as SendPort?;
      final raw = data['payload'] as Map<Object?, Object?>?;
      final payload = raw?.map(
        (key, value) => MapEntry(key.toString(), value?.toString()),
      );
      _pendingLaunchPath = null;
      unawaited(openFromPayload(payload: parsePayload(payload)));
    } catch (error, stackTrace) {
      _logger.error(
        'Notification action handling failed',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      reply?.send(null);
    }
  }

  String? _resolvePath({required Map<String, dynamic> payload}) {
    final path = _routes.resolve(payload);
    if (path == null && _routes.hasRoutingKey(payload)) {
      _logger.info('Ignored notification with a non-allowlisted route.');
    }
    return path;
  }

  Future<bool> _open({required String path}) async {
    try {
      await _navigation.navigateToPath(
        path: path,
        onFailure: (_) =>
            _logger.info('Could not open an allowlisted notification route.'),
      );
      return true;
    } catch (error, stackTrace) {
      _pendingLaunchPath = path;
      _logger.error(
        'Notification navigation failed',
        error: error,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
