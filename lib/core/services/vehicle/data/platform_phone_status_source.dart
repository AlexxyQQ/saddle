import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

import '../../logger/data/app_logger.dart';
import '../domain/call_activity.dart';
import '../domain/entities/phone_status.dart';
import '../domain/message_counts_store.dart';
import '../domain/phone_status_source.dart';
import 'helpers/status_frames.dart';

@LazySingleton(as: IPhoneStatusSource)
class PlatformPhoneStatusSource implements IPhoneStatusSource {
  PlatformPhoneStatusSource({
    required ICallActivity calls,
    required IMessageCountsStore messages,
    @ignoreParam MethodChannel channel = const MethodChannel(channelName),
  }) : _calls = calls,
       _messages = messages,
       _channel = channel;

  static const String channelName = 'saddle/phone';

  final ICallActivity _calls;
  final IMessageCountsStore _messages;
  final MethodChannel _channel;

  @override
  Future<PhoneStatus> read() async => (await _platform()).copyWith(
    callState: _calls.state,
    unreadMessages: _messages.current.unreadSms.clamp(0, 255),
  );

  Future<PhoneStatus> _platform() async {
    if (kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return const PhoneStatus();
    }
    try {
      final values =
          await _channel.invokeMapMethod<String, Object?>('status') ??
          const <String, Object?>{};
      int value(String key) => switch (values[key]) {
        final int number => number,
        _ => 0,
      };
      return PhoneStatus(
        batteryPercent: value('battery').clamp(0, 100),
        signalLevel: value('signal').clamp(0, 4),
        networkType: StatusFrames.networkTypeCode(
          telephonyType: value('network'),
        ),
        missedCalls: value('missedCalls').clamp(0, 255),
      );
    } on PlatformException catch (error, stack) {
      AppLogger.warning(
        'Phone status unavailable',
        error: error,
        stackTrace: stack,
        name: 'PhoneStatus',
      );
      return const PhoneStatus();
    } on MissingPluginException catch (error, stack) {
      AppLogger.warning(
        'Phone status channel missing',
        error: error,
        stackTrace: stack,
        name: 'PhoneStatus',
      );
      return const PhoneStatus();
    }
  }
}
