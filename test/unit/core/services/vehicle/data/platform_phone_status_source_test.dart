import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_message_counts_store.dart';
import 'package:saddle/core/services/vehicle/data/platform_phone_status_source.dart';
import 'package:saddle/core/services/vehicle/domain/entities/message_counts.dart';
import 'package:saddle/core/services/vehicle/domain/entities/phone_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(PlatformPhoneStatusSource.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('reads and clamps the native phone status', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => {
        'battery': 140,
        'signal': 3,
        'network': 13,
        'missedCalls': 2,
      },
    );
    final status = await PlatformPhoneStatusSource(
      calls: InMemoryCallActivity(),
      messages: InMemoryMessageCountsStore(),
    ).read();
    expect(status.batteryPercent, 100);
    expect(status.signalLevel, 3);
    expect(status.networkType, isNot(0));
    expect(status.missedCalls, 2);
  });

  test('a failing or missing channel reads as zeros', () async {
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'x'),
    );
    expect(
      await PlatformPhoneStatusSource(
        calls: InMemoryCallActivity(),
        messages: InMemoryMessageCountsStore(),
      ).read(),
      const PhoneStatus(),
    );
    messenger.setMockMethodCallHandler(channel, null);
    expect(
      await PlatformPhoneStatusSource(
        calls: InMemoryCallActivity(),
        messages: InMemoryMessageCountsStore(),
      ).read(),
      const PhoneStatus(),
    );
  });

  test('iOS reads the native status too', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (call) async => <String, Object?>{
            'battery': 64,
            'signal': 4,
            'network': 13,
            'missedCalls': 1,
          },
        );
    final status = await PlatformPhoneStatusSource(
      calls: InMemoryCallActivity(),
      messages: InMemoryMessageCountsStore(),
    ).read();
    expect(status.batteryPercent, 64);
    expect(status.signalLevel, 4);
    expect(status.missedCalls, 1);
  });

  test('other platforms read as zeros', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.linux;
    expect(
      await PlatformPhoneStatusSource(
        calls: InMemoryCallActivity(),
        messages: InMemoryMessageCountsStore(),
      ).read(),
      const PhoneStatus(),
    );
  });

  test(
    'carries the current call state and unread messages into the status',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async => {});
      final calls = InMemoryCallActivity()
        ..update(state: VehicleCallState.accepted);
      final messages = InMemoryMessageCountsStore()
        ..update(counts: const MessageCounts(unreadSms: 300));
      final status = await PlatformPhoneStatusSource(
        calls: calls,
        messages: messages,
      ).read();
      expect(status.callState, VehicleCallState.accepted);
      expect(status.unreadMessages, 255);
    },
  );
}
