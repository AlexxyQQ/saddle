import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/features/crash_alert/data/data_sources/remote/channel_crash_alert_data_source.dart';
import 'package:saddle/features/crash_alert/domain/enums/crash_message_mode.dart';
import 'package:saddle/features/crash_alert/domain/enums/sms_delivery_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const method = MethodChannel(ChannelCrashAlertDataSource.methodChannelName);
  const events = EventChannel(ChannelCrashAlertDataSource.eventChannelName);
  final calls = <MethodCall>[];
  String? smsCode;
  late StreamController<Object?> sensor;

  ChannelCrashAlertDataSource build(TargetPlatform platform) =>
      ChannelCrashAlertDataSource(platform: platform);

  setUp(() {
    calls.clear();
    smsCode = 'sent';
    sensor = StreamController<Object?>.broadcast();
    messenger
      ..setMockMethodCallHandler(method, (call) async {
        calls.add(call);
        return switch (call.method) {
          'sendSms' => smsCode,
          'composeSms' || 'setSampling' || 'takeOkPressed' => true,
          _ => null,
        };
      })
      ..setMockStreamHandler(
        events,
        MockStreamHandler.inline(
          onListen: (arguments, sink) {
            sensor.stream.listen(sink.success);
          },
        ),
      );
  });

  tearDown(() async {
    messenger
      ..setMockMethodCallHandler(method, null)
      ..setMockStreamHandler(events, null);
    await sensor.close();
  });

  test('Android sends texts by itself, iOS hands over a message', () {
    expect(
      build(TargetPlatform.android).messageMode,
      CrashMessageMode.silentSms,
    );
    expect(build(TargetPlatform.iOS).messageMode, CrashMessageMode.composeSms);
  });

  test('other platforms are unsupported and never call native', () async {
    final source = build(TargetPlatform.macOS);

    expect(source.supported, isFalse);
    expect(await source.setSampling(on: true), isFalse);
    expect(calls, isEmpty);
  });

  test('parses impacts and motion readings from the event stream', () async {
    final source = build(TargetPlatform.android);
    final impacts = <double>[];
    final motions = <double>[];
    final sub1 = source.impacts().listen((e) => impacts.add(e.peakG));
    final sub2 = source.motions().listen((e) => motions.add(e.deviationG));
    await Future<void>.delayed(Duration.zero);

    sensor
      ..add({'type': 'impact', 'atMs': 5, 'peakG': 7.5})
      ..add({'type': 'motion', 'atMs': 6, 'deviationG': 0.2})
      ..add('garbage');
    await Future<void>.delayed(Duration.zero);
    await sub1.cancel();
    await sub2.cancel();

    expect(impacts, [7.5]);
    expect(motions, [0.2]);
  });

  test('turns the native result code into a delivery status', () async {
    final source = build(TargetPlatform.android);

    smsCode = 'no_service';
    expect(
      await source.sendSms(number: '9841000001', text: 'hi'),
      SmsDeliveryStatus.noService,
    );
    expect(calls.single.arguments, {'number': '9841000001', 'text': 'hi'});
  });

  test('passes the alert details to native', () async {
    await build(TargetPlatform.iOS).showAlert(
      deadlineMs: 99,
      title: 't',
      body: 'b',
      okLabel: 'o',
      endBody: 'e',
      isTest: true,
    );

    expect(calls.single.method, 'showAlert');
    expect((calls.single.arguments as Map)['deadlineMs'], 99);
    expect((calls.single.arguments as Map)['endBody'], 'e');
  });
}
