import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../domain/entities/crash_impact.dart';
import '../../../domain/entities/crash_motion.dart';
import '../../../domain/enums/crash_message_mode.dart';
import '../../../domain/enums/sms_delivery_status.dart';
import 'crash_alert_platform_data_source.dart';

@LazySingleton(as: ICrashAlertPlatformDataSource)
class ChannelCrashAlertDataSource implements ICrashAlertPlatformDataSource {
  ChannelCrashAlertDataSource({
    @ignoreParam MethodChannel methods = const MethodChannel(methodChannelName),
    @ignoreParam EventChannel events = const EventChannel(eventChannelName),
    @ignoreParam TargetPlatform? platform,
  }) : _methods = methods,
       _events = events,
       _platform = platform ?? defaultTargetPlatform;

  static const String methodChannelName = 'saddle/crash_alert';
  static const String eventChannelName = 'saddle/crash_alert/events';

  final MethodChannel _methods;
  final EventChannel _events;
  final TargetPlatform _platform;
  Stream<Map<String, dynamic>>? _raw;

  @override
  bool get supported =>
      !kIsWeb &&
      (_platform == TargetPlatform.android || _platform == TargetPlatform.iOS);

  @override
  CrashMessageMode get messageMode => _platform == TargetPlatform.iOS
      ? CrashMessageMode.composeSms
      : CrashMessageMode.silentSms;

  Stream<Map<String, dynamic>> _stream() {
    if (!supported) {
      return const Stream.empty();
    }
    return _raw ??= _events
        .receiveBroadcastStream()
        .where((event) => event is Map)
        .map((event) => Map<String, dynamic>.from(event as Map))
        .asBroadcastStream();
  }

  @override
  Stream<CrashImpact> impacts() => _stream()
      .where((e) => e['type'] == 'impact')
      .map(
        (e) => CrashImpact(atMs: _int(e['atMs']), peakG: _double(e['peakG'])),
      );

  @override
  Stream<CrashMotion> motions() => _stream()
      .where((e) => e['type'] == 'motion')
      .map(
        (e) => CrashMotion(
          atMs: _int(e['atMs']),
          deviationG: _double(e['deviationG']),
        ),
      );

  @override
  Stream<void> okPresses() => _stream().where((e) => e['type'] == 'ok');

  @override
  Future<bool> setSampling({required bool on}) async =>
      await _invoke<bool>('setSampling', {'on': on}) ?? false;

  @override
  Future<void> showAlert({
    required int deadlineMs,
    required String title,
    required String body,
    required String okLabel,
    required String endBody,
    required bool isTest,
  }) async {
    await _invoke<bool>('showAlert', {
      'deadlineMs': deadlineMs,
      'title': title,
      'body': body,
      'okLabel': okLabel,
      'endBody': endBody,
      'isTest': isTest,
    });
  }

  @override
  Future<void> clearAlert() async {
    await _invoke<bool>('clearAlert');
  }

  @override
  Future<bool> takeOkPressed() async =>
      await _invoke<bool>('takeOkPressed') ?? false;

  @override
  Future<SmsDeliveryStatus> sendSms({
    required String number,
    required String text,
  }) async {
    final code = await _invoke<String>('sendSms', {
      'number': number,
      'text': text,
    });
    return SmsDeliveryStatus.parse(code: code);
  }

  @override
  Future<bool> composeSms({
    required List<String> numbers,
    required String text,
  }) async =>
      await _invoke<bool>('composeSms', {'numbers': numbers, 'text': text}) ??
      false;

  Future<T?> _invoke<T>(
    String method, [
    Map<String, Object?>? arguments,
  ]) async {
    if (!supported) {
      return null;
    }
    try {
      return await _methods.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw UnknownException(debugMessage: error.message, cause: error);
    } on MissingPluginException catch (error) {
      throw UnknownException(debugMessage: error.message, cause: error);
    }
  }

  static int _int(Object? value) => (value as num?)?.toInt() ?? 0;

  static double _double(Object? value) => (value as num?)?.toDouble() ?? 0;
}
