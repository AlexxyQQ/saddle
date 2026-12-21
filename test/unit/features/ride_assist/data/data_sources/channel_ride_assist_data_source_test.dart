import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/ride_assist/data/data_sources/remote/channel_ride_assist_data_source.dart';
import 'package:saddle/features/ride_assist/data/models/ride_event_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const methods = MethodChannel(ChannelRideAssistDataSource.methodChannelName);
  const events = EventChannel(ChannelRideAssistDataSource.eventChannelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  void answer(Object? Function(MethodCall call) reply) =>
      messenger.setMockMethodCallHandler(methods, (call) async {
        calls.add(call);
        return reply(call);
      });

  setUp(() {
    calls.clear();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger
      ..setMockMethodCallHandler(methods, null)
      ..setMockStreamHandler(events, null);
  });

  group('events', () {
    test('parses native maps and drops unreadable ones', () async {
      messenger.setMockStreamHandler(
        events,
        MockStreamHandler.inline(
          onListen: (arguments, sink) {
            sink
              ..success(<Object?, Object?>{
                'type': 'snapshot',
                'maps': [
                  <Object?, Object?>{'type': 'maps', 'key': 'a'},
                ],
                'calls': <Object?>[],
              })
              ..success('noise')
              ..success(<Object?, Object?>{'type': 1})
              ..success(<Object?, Object?>{'type': 'phone', 'state': 'idle'})
              ..endOfStream();
          },
        ),
      );
      final received = await ChannelRideAssistDataSource().events().toList();
      expect(received, hasLength(2));
      expect(received.first.maps.single.key, 'a');
      expect(received.last.state, 'idle');
    });

    test('maps permission errors', () async {
      messenger.setMockStreamHandler(
        events,
        MockStreamHandler.inline(
          onListen: (arguments, sink) =>
              sink.error(code: 'permission_denied', message: 'no'),
        ),
      );
      await expectLater(
        ChannelRideAssistDataSource().events(),
        emitsError(isA<PermissionException>()),
      );
    });

    test('shares one platform subscription', () {
      final source = ChannelRideAssistDataSource();
      expect(identical(source.events(), source.events()), isTrue);
    });

    test('iOS listens for CallKit phone events', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      messenger.setMockStreamHandler(
        events,
        MockStreamHandler.inline(
          onListen: (arguments, sink) {
            sink
              ..success(<Object?, Object?>{'type': 'phone', 'state': 'ringing'})
              ..endOfStream();
          },
        ),
      );
      final received = await ChannelRideAssistDataSource().events().toList();
      expect(received.single.state, 'ringing');
    });

    test('is empty off Android and iOS', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(await ChannelRideAssistDataSource().events().toList(), isEmpty);
    });
  });

  test('parse ignores non-maps', () {
    expect(ChannelRideAssistDataSource.parse(raw: null), isNull);
    expect(
      ChannelRideAssistDataSource.parse(raw: {'type': 'phone'}),
      const RideEventModel(type: 'phone'),
    );
  });

  group('methods', () {
    test('accept and end call', () async {
      answer((_) => true);
      final source = ChannelRideAssistDataSource();
      await source.acceptCall();
      await source.endCall();
      expect(calls.map((call) => call.method), ['acceptCall', 'endCall']);
    });

    test('a refused call throws', () async {
      answer((_) => false);
      await expectLater(
        ChannelRideAssistDataSource().acceptCall(),
        throwsA(isA<UnknownException>()),
      );
    });

    test('sends an SMS with its arguments', () async {
      answer((_) => true);
      await ChannelRideAssistDataSource().sendSms(number: '123', text: 'Hi');
      expect(calls.single.method, 'sendSms');
      expect(calls.single.arguments, {'number': '123', 'text': 'Hi'});
    });

    test('reads the last call number', () async {
      answer((_) => '9876543210');
      final number = await ChannelRideAssistDataSource().lastCallNumber(
        within: const Duration(minutes: 2),
      );
      expect(number, '9876543210');
      expect(calls.single.arguments, {'withinMs': 120000});
    });

    test('permission errors become PermissionException', () async {
      answer((_) => throw PlatformException(code: 'permission_denied'));
      await expectLater(
        ChannelRideAssistDataSource().sendSms(number: '1', text: 'x'),
        throwsA(isA<PermissionException>()),
      );
    });

    test('other errors become UnknownException', () async {
      answer((_) => throw PlatformException(code: 'failed'));
      await expectLater(
        ChannelRideAssistDataSource().endCall(),
        throwsA(isA<UnknownException>()),
      );
      messenger.setMockMethodCallHandler(methods, null);
      await expectLater(
        ChannelRideAssistDataSource().endCall(),
        throwsA(isA<UnknownException>()),
      );
    });

    test('are refused off Android', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      await expectLater(
        ChannelRideAssistDataSource().acceptCall(),
        throwsA(isA<UnknownException>()),
      );
      expect(calls, isEmpty);
    });
  });
}
