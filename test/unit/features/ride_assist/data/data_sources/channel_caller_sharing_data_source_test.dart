import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/ride_assist/data/data_sources/remote/channel_caller_sharing_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ChannelCallerSharingDataSource.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> native(Object? authorized) => messenger.handlePlatformMessage(
    channel.name,
    channel.codec.encodeMethodCall(
      MethodCall(ChannelCallerSharingDataSource.authorizedMethod, authorized),
    ),
    (_) {},
  );

  test('sends the address and relays the authorization', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    final source = ChannelCallerSharingDataSource(supported: true);
    final seen = <bool>[];
    final sub = source.authorized().listen(seen.add);
    await source.share(address: 'A');
    await source.share(address: null);
    await native(true);
    await native(false);
    expect(calls.map((call) => call.method), ['share', 'share']);
    expect(calls.map((call) => call.arguments), [
      {'address': 'A'},
      {'address': null},
    ]);
    expect(seen, [true, false]);
    await sub.cancel();
    await source.dispose();
  });

  test('platform errors become app exceptions', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'boom'),
    );
    final source = ChannelCallerSharingDataSource(supported: true);
    await expectLater(
      source.share(address: 'A'),
      throwsA(isA<UnknownException>()),
    );
    messenger.setMockMethodCallHandler(channel, null);
    await expectLater(
      source.share(address: 'A'),
      throwsA(isA<UnknownException>()),
    );
  });

  test('is silent where it is not supported', () async {
    final source = ChannelCallerSharingDataSource(supported: false);
    await source.share(address: 'A');
    expect(await source.authorized().isEmpty, isTrue);
  });
}
