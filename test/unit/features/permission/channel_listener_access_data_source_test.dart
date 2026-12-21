import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/permission/data/data_sources/channel_listener_access_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ChannelListenerAccessDataSource.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final methods = <String>[];

  void answer(Object? Function(MethodCall call) reply) =>
      messenger.setMockMethodCallHandler(channel, (call) async {
        methods.add(call.method);
        return reply(call);
      });

  setUp(methods.clear);

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('is supported on Android only', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(ChannelListenerAccessDataSource().isSupported, isTrue);
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(ChannelListenerAccessDataSource().isSupported, isFalse);
  });

  test('reads whether the listener is enabled', () async {
    answer((_) => true);
    expect(await ChannelListenerAccessDataSource().isEnabled(), isTrue);
    answer((_) => null);
    expect(await ChannelListenerAccessDataSource().isEnabled(), isFalse);
    expect(methods, ['isListenerEnabled', 'isListenerEnabled']);
  });

  test('opens the listener settings', () async {
    answer((_) => true);
    await ChannelListenerAccessDataSource().openSettings();
    expect(methods, ['openListenerSettings']);
  });

  test('channel errors become UnknownException', () async {
    answer((_) => throw PlatformException(code: 'unavailable'));
    await expectLater(
      ChannelListenerAccessDataSource().openSettings(),
      throwsA(isA<UnknownException>()),
    );
    messenger.setMockMethodCallHandler(channel, null);
    await expectLater(
      ChannelListenerAccessDataSource().isEnabled(),
      throwsA(isA<UnknownException>()),
    );
  });
}
