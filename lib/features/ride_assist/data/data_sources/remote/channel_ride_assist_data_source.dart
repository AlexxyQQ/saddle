import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/services/logger/data/app_logger.dart';
import '../../models/ride_event_model.dart';
import 'ride_assist_platform_data_source.dart';

@LazySingleton(as: IRideAssistPlatformDataSource)
class ChannelRideAssistDataSource implements IRideAssistPlatformDataSource {
  ChannelRideAssistDataSource({
    @ignoreParam MethodChannel methods = const MethodChannel(methodChannelName),
    @ignoreParam
    EventChannel notifications = const EventChannel(eventChannelName),
  }) : _methods = methods,
       _notifications = notifications;

  static const String methodChannelName = 'saddle/ride_assist';
  static const String eventChannelName = 'saddle/notifications';
  static const String permissionDenied = 'permission_denied';

  final MethodChannel _methods;
  final EventChannel _notifications;
  Stream<RideEventModel>? _events;

  bool get _callControlSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  bool get _eventsSupported =>
      _callControlSupported ||
      (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Stream<RideEventModel> events() {
    if (!_eventsSupported) {
      return const Stream.empty();
    }
    return _events ??= _notifications
        .receiveBroadcastStream()
        .transform(
          StreamTransformer<Object?, RideEventModel>.fromHandlers(
            handleData: (raw, sink) {
              final model = parse(raw: raw);
              if (model != null) {
                sink.add(model);
              }
            },
            handleError: (error, stack, sink) =>
                sink.addError(_mapError(error), stack),
          ),
        )
        .asBroadcastStream();
  }

  static RideEventModel? parse({required Object? raw}) {
    final json = _json(raw);
    if (json is! Map<String, dynamic>) {
      return null;
    }
    try {
      return RideEventModel.fromJson(json);
    } on Object catch (error, stack) {
      AppLogger.warning(
        'Unreadable ride event',
        error: error,
        stackTrace: stack,
      );
      return null;
    }
  }

  static Object? _json(Object? value) => switch (value) {
    final Map<Object?, Object?> map => <String, dynamic>{
      for (final entry in map.entries) '${entry.key}': _json(entry.value),
    },
    final List<Object?> list => [for (final item in list) _json(item)],
    _ => value,
  };

  @override
  Future<void> acceptCall() => _expectTrue(method: 'acceptCall');

  @override
  Future<void> endCall() => _expectTrue(method: 'endCall');

  @override
  Future<String?> lastCallNumber({required Duration within}) => _invoke(
    () => _methods.invokeMethod<String>('lastCallNumber', {
      'withinMs': within.inMilliseconds,
    }),
  );

  @override
  Future<void> sendSms({required String number, required String text}) =>
      _expectTrue(
        method: 'sendSms',
        arguments: {'number': number, 'text': text},
      );

  Future<void> _expectTrue({
    required String method,
    Map<String, Object?>? arguments,
  }) async {
    final ok = await _invoke(
      () => _methods.invokeMethod<bool>(method, arguments),
    );
    if (ok != true) {
      throw UnknownException(debugMessage: '$method was refused');
    }
  }

  Future<T?> _invoke<T>(Future<T?> Function() call) async {
    if (!_callControlSupported) {
      throw const UnknownException(debugMessage: 'Android only');
    }
    try {
      return await call();
    } on Object catch (error) {
      throw _mapError(error);
    }
  }

  static AppException _mapError(Object error) => switch (error) {
    final AppException known => known,
    PlatformException(code: permissionDenied, :final message) =>
      PermissionException(debugMessage: message, cause: error),
    final PlatformException platform => UnknownException(
      debugMessage: platform.message,
      cause: platform,
    ),
    final MissingPluginException missing => UnknownException(
      debugMessage: missing.message,
      cause: missing,
    ),
    _ => UnknownException(cause: error),
  };
}
