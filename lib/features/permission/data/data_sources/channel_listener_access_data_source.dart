import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../../../core/error/app_exception.dart';
import 'listener_access_data_source.dart';

@LazySingleton(as: IListenerAccessDataSource)
class ChannelListenerAccessDataSource implements IListenerAccessDataSource {
  ChannelListenerAccessDataSource({
    @ignoreParam MethodChannel channel = const MethodChannel(channelName),
  }) : _channel = channel;

  static const String channelName = 'saddle/ride_assist';

  final MethodChannel _channel;

  @override
  bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  @override
  Future<bool> isEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isListenerEnabled') ?? false;
    } on PlatformException catch (error) {
      throw UnknownException(debugMessage: error.message, cause: error);
    } on MissingPluginException catch (error) {
      throw UnknownException(debugMessage: error.message, cause: error);
    }
  }

  @override
  Future<void> openSettings() async {
    try {
      await _channel.invokeMethod<bool>('openListenerSettings');
    } on PlatformException catch (error) {
      throw UnknownException(debugMessage: error.message, cause: error);
    } on MissingPluginException catch (error) {
      throw UnknownException(debugMessage: error.message, cause: error);
    }
  }
}
