import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/data/helpers/cluster_control_frames.dart';
import 'package:saddle/core/services/vehicle/data/preferences_cluster_settings_store.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/vehicle_link.dart';
import 'package:saddle/features/vehicle_settings/data/services/vehicle_cluster_control.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/cluster_control_info.dart';

import '../../../../../helpers/in_memory_preferences_store.dart';

class _Link extends Mock implements IVehicleLink {}

void main() {
  final now = DateTime(2026, 11, 4, 21, 5, 7);
  late _Link link;
  late InMemoryPreferencesStore prefs;
  late PreferencesClusterSettingsStore store;
  late StreamController<VehicleLinkStatus> statuses;
  late StreamController<VehicleModel> models;
  late VehicleClusterControl control;

  setUp(() {
    link = _Link();
    prefs = InMemoryPreferencesStore();
    store = PreferencesClusterSettingsStore(prefs: prefs);
    statuses = StreamController.broadcast(sync: true);
    models = StreamController.broadcast(sync: true);
    when(() => link.status).thenAnswer((_) => statuses.stream);
    when(() => link.models).thenAnswer((_) => models.stream);
    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
    when(() => link.currentModel).thenReturn(VehicleModel.jupiterU279);
    when(() => link.startFindMe()).thenAnswer((_) async => true);
    when(() => link.send(frame: any(named: 'frame'))).thenAnswer((_) async {});
    control = VehicleClusterControl(link: link, store: store, clock: () => now);
  });

  tearDown(() async {
    await statuses.close();
    await models.close();
  });

  test('never registers an auto-send ready task on connect', () {
    expect(control.current.connected, isTrue);
    verifyNever(() => link.send(frame: any(named: 'frame')));
  });

  test('findMe forwards to link.startFindMe', () async {
    final result = await control.findMe();
    expect(result.getRight().toNullable(), isTrue);
    verify(() => link.startFindMe()).called(1);
  });

  test(
    'brightness refuses writes until auto turn-signal cutoff is chosen',
    () async {
      final before = await control.setBrightness(level: 3);
      expect(before.getLeft().toNullable()?.type, FailureType.validation);
      verifyNever(() => link.send(frame: any(named: 'frame')));

      final cutoffResult = await control.setTurnSignalCutoff(enabled: true);
      expect(cutoffResult.isRight(), isTrue);
      verify(
        () => link.send(
          frame: ClusterControlFrames.brightness(
            model: VehicleModel.jupiterU279,
            level: ClusterControlInfo.defaultLevel,
            autoTurnSignalCutoff: true,
            now: now,
          )!,
        ),
      ).called(1);

      final brightnessResult = await control.setBrightness(level: 9);
      expect(brightnessResult.isRight(), isTrue);
      expect(store.brightnessLevel, ClusterControlInfo.maxLevel);
      verify(
        () => link.send(
          frame: ClusterControlFrames.brightness(
            model: VehicleModel.jupiterU279,
            level: ClusterControlInfo.maxLevel,
            autoTurnSignalCutoff: true,
            now: now,
          )!,
        ),
      ).called(1);
    },
  );

  test('offline and unsupported models return failures', () async {
    await store.setTurnSignalCutoff(enabled: false);
    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.disconnected);
    expect(
      (await control.setBrightness(level: 2)).getLeft().toNullable()?.type,
      FailureType.bluetooth,
    );

    when(() => link.currentStatus).thenReturn(VehicleLinkStatus.connected);
    when(() => link.currentModel).thenReturn(VehicleModel.raider);
    expect(
      (await control.setBrightness(level: 2)).getLeft().toNullable()?.type,
      FailureType.validation,
    );
  });

  test('watch publishes link, model and preference updates', () async {
    final seen = <ClusterControlInfo>[];
    final sub = control.watch().listen(seen.add);
    await pumpEventQueue();
    await control.setTurnSignalCutoff(enabled: false);
    when(() => link.currentModel).thenReturn(VehicleModel.ntorqU812);
    models.add(VehicleModel.ntorqU812);
    await pumpEventQueue();
    expect(seen, const [
      ClusterControlInfo(model: VehicleModel.jupiterU279, connected: true),
      ClusterControlInfo(
        model: VehicleModel.jupiterU279,
        connected: true,
        turnSignalCutoff: false,
      ),
      ClusterControlInfo(
        model: VehicleModel.ntorqU812,
        connected: true,
        turnSignalCutoff: false,
      ),
    ]);
    await sub.cancel();
  });
}
