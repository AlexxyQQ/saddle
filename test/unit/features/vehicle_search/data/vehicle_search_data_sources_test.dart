import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/features/vehicle_search/data/data_sources/local/preferences_vehicle_search_data_source.dart';
import 'package:saddle/features/vehicle_search/data/data_sources/remote/channel_vehicle_search_data_source.dart';
import 'package:saddle/features/vehicle_search/data/models/vehicle_search_notice_model.dart';
import 'package:saddle/features/vehicle_search/domain/entities/vehicle_search_notice.dart';
import 'package:saddle/features/vehicle_search/domain/entities/vehicle_search_status.dart';
import 'package:saddle/features/vehicle_search/domain/enums/vehicle_search_phase.dart';
import 'package:saddle/features/vehicle_search/domain/enums/vehicle_search_signal.dart';

import '../../../../helpers/in_memory_preferences_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const notice = VehicleSearchNotice(
    status: VehicleSearchStatus(
      phase: VehicleSearchPhase.connected,
      persistent: true,
      vehicle: PairedVehicle(address: 'AA:BB', name: 'Ntorq'),
    ),
    searchingTitle: 'Searching for Ntorq…',
    connectedTitle: 'Connected to Ntorq',
    hint: 'hint',
    stopLabel: 'Stop searching',
  );

  group('PreferencesVehicleSearchDataSource', () {
    test('defaults to searching in the background', () {
      final source = PreferencesVehicleSearchDataSource(
        prefs: InMemoryPreferencesStore(),
      );

      expect(source.readEnabled(), isTrue);
    });

    test('saves the setting and reports the change', () async {
      final source = PreferencesVehicleSearchDataSource(
        prefs: InMemoryPreferencesStore(),
      );
      final seen = <bool>[];
      final sub = source.watchEnabled().listen(seen.add);
      await Future<void>.delayed(Duration.zero);

      await source.saveEnabled(enabled: false);
      await Future<void>.delayed(Duration.zero);

      expect(source.readEnabled(), isFalse);
      expect(seen, [true, false]);
      await sub.cancel();
    });
  });

  group('VehicleSearchNoticeModel', () {
    test('tells the platform to run a persistent connected service', () {
      final json = VehicleSearchNoticeModel.fromEntity(notice: notice).toJson();

      expect(json, {
        'active': true,
        'persistent': true,
        'connected': true,
        'searching': 'Searching for Ntorq…',
        'connectedTitle': 'Connected to Ntorq',
        'hint': 'hint',
        'stop': 'Stop searching',
        'address': 'AA:BB',
      });
    });

    test('stops the service when search is paused', () {
      final model = VehicleSearchNoticeModel.fromEntity(
        notice: notice.copyWith(
          status: notice.status.copyWith(phase: VehicleSearchPhase.paused),
        ),
      );

      expect(model.active, isFalse);
      expect(model.connected, isFalse);
    });
  });

  group('ChannelVehicleSearchDataSource', () {
    const channel = MethodChannel('test/vehicle_search');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <MethodCall>[];

    setUp(calls.clear);
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    void answer(Object? Function(MethodCall call) reply) =>
        messenger.setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return reply(call);
        });

    test('sends the notice and returns whether the service runs', () async {
      answer((_) => true);
      final source = ChannelVehicleSearchDataSource(
        channel: channel,
        supported: true,
      );

      final started = await source.update(
        notice: VehicleSearchNoticeModel.fromEntity(notice: notice),
      );

      expect(started, isTrue);
      expect(calls.single.method, 'update');
      expect((calls.single.arguments as Map)['address'], 'AA:BB');
    });

    test('reads and clears a pending stop request', () async {
      answer((_) => true);
      final source = ChannelVehicleSearchDataSource(
        channel: channel,
        supported: true,
      );

      expect(await source.takeStopRequest(), isTrue);
      expect(calls.single.method, 'takeStopRequest');
    });

    test('treats a missing platform side as not running', () async {
      final source = ChannelVehicleSearchDataSource(
        channel: channel,
        supported: true,
      );

      expect(await source.takeStopRequest(), isFalse);
    });

    test('does nothing on unsupported platforms', () async {
      answer((_) => true);
      final source = ChannelVehicleSearchDataSource(
        channel: channel,
        supported: false,
      );

      expect(await source.takeStopRequest(), isFalse);
      expect(calls, isEmpty);
      expect(await source.signals().isEmpty, isTrue);
    });

    test('maps platform errors to an app exception', () async {
      answer((_) => throw PlatformException(code: 'boom'));
      final source = ChannelVehicleSearchDataSource(
        channel: channel,
        supported: true,
      );

      expect(source.takeStopRequest, throwsA(isA<UnknownException>()));
    });

    test('forwards nearby and stop signals from the platform', () async {
      final source = ChannelVehicleSearchDataSource(
        channel: channel,
        supported: true,
      );
      final seen = <VehicleSearchSignal>[];
      final sub = source.signals().listen(seen.add);

      for (final method in ['nearby', 'stopRequested']) {
        await messenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(MethodCall(method)),
          (_) {},
        );
      }

      expect(seen, [
        VehicleSearchSignal.nearby,
        VehicleSearchSignal.stopRequested,
      ]);
      await sub.cancel();
    });
  });
}
