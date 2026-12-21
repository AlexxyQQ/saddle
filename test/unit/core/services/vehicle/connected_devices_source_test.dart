import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/services/vehicle/data/connected_devices_source.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel(ConnectedDevicesSource.channelName);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    test(
      'lists only vehicle displays already linked to the phone on $platform',
      () async {
        debugDefaultTargetPlatformOverride = platform;
        messenger.setMockMethodCallHandler(
          channel,
          (call) async => [
            {'address': 'AA', 'name': 'TVSBT01'},
            {'address': 'BB', 'name': 'TVS HUD'},
            {'address': 'CC', 'name': 'Headphones'},
          ],
        );
        expect(await ConnectedDevicesSource().connectedClusters(), const [
          PairedVehicle(address: 'AA', name: 'TVSBT01', bleName: 'TVSBT01'),
        ]);
      },
    );
  }

  test('a platform failure means nothing is linked', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(
      channel,
      (call) async => throw PlatformException(code: 'denied'),
    );
    expect(await ConnectedDevicesSource().connectedClusters(), isEmpty);
  });

  test('other platforms skip the lookup', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    expect(await ConnectedDevicesSource().connectedClusters(), isEmpty);
  });
}
