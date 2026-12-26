import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/core/services/vehicle/data/helpers/cluster_control_frames.dart';
import 'package:saddle/core/services/vehicle/data/in_memory_call_activity.dart';
import 'package:saddle/core/services/vehicle/data/preferences_cluster_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/enums/ancs_command.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_call_state.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/ride_assist/data/data_sources/remote/caller_sharing_data_source.dart';
import 'package:saddle/features/ride_assist/data/services/vehicle_caller_sharing.dart';
import 'package:saddle/features/ride_assist/domain/enums/caller_sharing_status.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

class _Link extends Mock implements IVehicleLink {}

class _Remote implements ICallerSharingDataSource {
  final authorized$ = StreamController<bool>.broadcast(sync: true);
  final shared = <String?>[];
  bool fails = false;

  @override
  bool supported = true;

  @override
  Stream<bool> authorized() => authorized$.stream;

  @override
  Future<void> dispose() => authorized$.close();

  @override
  Future<void> share({required String? address}) async {
    shared.add(address);
    if (fails) {
      throw const UnknownException();
    }
  }
}

void main() {
  setUpAll(() => registerFallbackValue(Duration.zero));

  const address = '7E4B1F60-0000-4000-8000-000000000001';
  late _Link link;
  late _Remote remote;
  late InMemoryPreferencesStore prefs;
  late InMemoryCallActivity calls;
  late PreferencesClusterSettingsStore clusterSettings;
  late StreamController<VehicleLinkStatus> statuses;
  late StreamController<VehicleModel> models;
  late VehicleCallerSharing sharing;

  void status(VehicleLinkStatus value) {
    when(() => link.currentStatus).thenReturn(value);
    statuses.add(value);
  }

  void setModel(VehicleModel model) {
    when(() => link.currentModel).thenReturn(model);
    models.add(model);
  }

  setUp(() {
    link = _Link();
    remote = _Remote();
    prefs = InMemoryPreferencesStore();
    calls = InMemoryCallActivity();
    clusterSettings = PreferencesClusterSettingsStore(prefs: prefs);
    statuses = StreamController.broadcast(sync: true);
    models = StreamController.broadcast(sync: true);
    when(() => link.status).thenAnswer((_) => statuses.stream);
    when(() => link.models).thenAnswer((_) => models.stream);
    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
    when(() => link.currentAddress).thenReturn(address);
    when(() => link.currentModel).thenReturn(VehicleModel.ntorqU577Premium);
    when(() => link.send(frame: any(named: 'frame'))).thenAnswer((_) async {});
    when(
      () => link.pauseCycle(maxPause: any(named: 'maxPause')),
    ).thenReturn(null);
    when(() => link.resumeCycle()).thenReturn(null);
    sharing = VehicleCallerSharing(
      link: link,
      remote: remote,
      prefs: prefs,
      calls: calls,
      clusterSettings: clusterSettings,
    );
  });

  tearDown(() async {
    await sharing.dispose();
    await remote.dispose();
    await statuses.close();
    await models.close();
  });

  test('is off and asks for nothing until it is turned on', () {
    sharing.start();
    expect(sharing.current, CallerSharingStatus.off);
    expect(remote.shared, isEmpty);
    verifyNever(() => link.send(frame: any(named: 'frame')));
  });

  test('turning it on asks iOS and follows the answer', () async {
    sharing.start();
    final seen = <CallerSharingStatus>[];
    final sub = sharing.watch().listen(seen.add);
    await sharing.setEnabled(enabled: true);
    expect(remote.shared, [address]);
    expect(sharing.current, CallerSharingStatus.needsAccess);
    remote.authorized$.add(true);
    expect(sharing.current, CallerSharingStatus.active);
    remote.authorized$.add(false);
    expect(sharing.current, CallerSharingStatus.needsAccess);
    await sharing.setEnabled(enabled: false);
    expect(remote.shared, [address, null]);
    await Future<void>.delayed(Duration.zero);
    expect(seen, [
      CallerSharingStatus.off,
      CallerSharingStatus.needsAccess,
      CallerSharingStatus.active,
      CallerSharingStatus.needsAccess,
      CallerSharingStatus.off,
    ]);
    await sub.cancel();
  });

  test('sends ANCS control frame once per connection on U577', () async {
    await clusterSettings.setBrightnessLevel(level: 2);
    await prefs.setBool(key: VehicleCallerSharing.enabledKey, value: true);
    sharing.start();
    remote.authorized$.add(true);
    remote.authorized$.add(true);
    final expected = ClusterControlFrames.ancs(
      model: VehicleModel.ntorqU577Premium,
      level: 2,
      command: AncsCommand.normal,
    )!;
    verify(() => link.send(frame: expected)).called(1);

    status(VehicleLinkStatus.connecting);
    status(VehicleLinkStatus.connected);
    remote.authorized$.add(true);
    verify(() => link.send(frame: expected)).called(1);
  });

  test(
    'uses default brightness level and skips ANCS on other models',
    () async {
      setModel(VehicleModel.ntorqU812);
      await prefs.setBool(key: VehicleCallerSharing.enabledKey, value: true);
      sharing.start();
      remote.authorized$.add(true);
      verifyNever(() => link.send(frame: any(named: 'frame')));

      setModel(VehicleModel.ntorqU577Base);
      final expected = ClusterControlFrames.ancs(
        model: VehicleModel.ntorqU577Base,
        level: ClusterControlFrames.defaultLevel,
        command: AncsCommand.normal,
      )!;
      verify(() => link.send(frame: expected)).called(1);
    },
  );

  test(
    'pauses cyclic frames while ringing on supported models and resumes',
    () async {
      setModel(VehicleModel.raider);
      await prefs.setBool(key: VehicleCallerSharing.enabledKey, value: true);
      sharing.start();
      remote.authorized$.add(true);
      verifyNever(() => link.send(frame: any(named: 'frame')));

      calls.update(state: VehicleCallState.ringing);
      verify(
        () => link.pauseCycle(maxPause: VehicleCallerSharing.maxCallPause),
      ).called(1);

      calls.update(state: VehicleCallState.accepted);
      verify(() => link.resumeCycle()).called(1);

      calls.update(state: VehicleCallState.ringing);
      verify(
        () => link.pauseCycle(maxPause: VehicleCallerSharing.maxCallPause),
      ).called(1);
      calls.update(state: VehicleCallState.ended);
      verify(() => link.resumeCycle()).called(1);
    },
  );

  test(
    'does not pause cyclic frames on models outside the iOS ANCS list',
    () async {
      for (final model in [
        VehicleModel.jupiterU279,
        VehicleModel.ronin,
        VehicleModel.ntorqN251,
        VehicleModel.iqubeU829,
      ]) {
        setModel(model);
        await prefs.setBool(key: VehicleCallerSharing.enabledKey, value: true);
        sharing.start();
        remote.authorized$.add(true);
        calls.update(state: VehicleCallState.ringing);
        verifyNever(() => link.pauseCycle(maxPause: any(named: 'maxPause')));
        calls.update(state: VehicleCallState.idle);
      }
    },
  );

  test('lets go with the link and asks again on reconnect', () async {
    await prefs.setBool(key: VehicleCallerSharing.enabledKey, value: true);
    sharing.start();
    remote.authorized$.add(true);
    status(VehicleLinkStatus.connecting);
    expect(sharing.current, CallerSharingStatus.waiting);
    remote.authorized$.add(true);
    expect(sharing.current, CallerSharingStatus.waiting);
    status(VehicleLinkStatus.connected);
    expect(sharing.current, CallerSharingStatus.needsAccess);
    expect(remote.shared, [address, null, address]);
  });

  test('a failed request leaves the access missing', () async {
    remote.fails = true;
    sharing.start();
    expect((await sharing.setEnabled(enabled: true)).isRight(), isTrue);
    expect(sharing.current, CallerSharingStatus.needsAccess);
  });

  test('does nothing where iOS sharing does not exist', () async {
    remote.supported = false;
    sharing.start();
    await sharing.setEnabled(enabled: true);
    expect(sharing.current, CallerSharingStatus.off);
    expect(remote.shared, isEmpty);
  });
}
