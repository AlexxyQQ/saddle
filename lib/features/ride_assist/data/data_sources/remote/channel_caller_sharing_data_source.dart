import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import 'caller_sharing_data_source.dart';

@LazySingleton(as: ICallerSharingDataSource)
class ChannelCallerSharingDataSource implements ICallerSharingDataSource {
  ChannelCallerSharingDataSource({
    @ignoreParam MethodChannel channel = const MethodChannel(channelName),
    @ignoreParam bool? supported,
  }) : _channel = channel,
       supported =
           supported ??
           (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  static const String channelName = 'saddle/notification_sharing';
  static const String authorizedMethod = 'authorized';

  final MethodChannel _channel;

  @override
  final bool supported;

  late final StreamController<bool> _authorized = StreamController.broadcast(
    onListen: () => _channel.setMethodCallHandler(_onCall),
    onCancel: () => _channel.setMethodCallHandler(null),
  );

  @override
  Stream<bool> authorized() =>
      supported ? _authorized.stream : const Stream.empty();

  @override
  Future<void> share({required String? address}) async {
    if (!supported) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('share', {'address': address});
    } on PlatformException catch (error) {
      throw UnknownException(debugMessage: error.code, cause: error);
    } on MissingPluginException catch (error) {
      throw UnknownException(cause: error);
    }
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method != authorizedMethod) {
      throw MissingPluginException(call.method);
    }
    _authorized.add(call.arguments == true);
  }

  @override
  @disposeMethod
  Future<void> dispose() async {
    _channel.setMethodCallHandler(null);
    await _authorized.close();
  }
}
