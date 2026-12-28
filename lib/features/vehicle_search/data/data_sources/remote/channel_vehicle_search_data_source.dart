import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../domain/enums/vehicle_search_signal.dart';
import '../../models/vehicle_search_notice_model.dart';
import 'vehicle_search_platform_data_source.dart';

@LazySingleton(as: IVehicleSearchPlatformDataSource)
class ChannelVehicleSearchDataSource
    implements IVehicleSearchPlatformDataSource {
  ChannelVehicleSearchDataSource({
    @ignoreParam MethodChannel channel = const MethodChannel(channelName),
    @ignoreParam bool? supported,
  }) : _channel = channel,
       _supported =
           supported ??
           (!kIsWeb &&
               const {
                 TargetPlatform.android,
                 TargetPlatform.iOS,
               }.contains(defaultTargetPlatform));

  static const String channelName = 'saddle/vehicle_search';

  final MethodChannel _channel;
  final bool _supported;
  late final StreamController<VehicleSearchSignal> _signals =
      StreamController.broadcast(
        onListen: () => _channel.setMethodCallHandler(_onCall),
        onCancel: () => _channel.setMethodCallHandler(null),
      );

  @override
  Future<bool> update({required VehicleSearchNoticeModel notice}) async =>
      await _invoke<bool>(method: 'update', arguments: notice.toJson()) ??
      false;

  @override
  Future<bool> takeStopRequest() async =>
      await _invoke<bool>(method: 'takeStopRequest') ?? false;

  @override
  Stream<VehicleSearchSignal> signals() {
    if (!_supported) {
      return const Stream.empty();
    }
    return _signals.stream;
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _signals.close();
  }

  Future<void> _onCall(MethodCall call) async {
    final signal = VehicleSearchSignal.values
        .where((value) => value.name == call.method)
        .firstOrNull;
    if (signal == null) {
      throw MissingPluginException(call.method);
    }
    _signals.add(signal);
  }

  Future<T?> _invoke<T>({
    required String method,
    Map<String, Object?>? arguments,
  }) async {
    if (!_supported) {
      return null;
    }
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    } on PlatformException catch (error) {
      throw UnknownException(debugMessage: error.code, cause: error);
    }
  }
}
