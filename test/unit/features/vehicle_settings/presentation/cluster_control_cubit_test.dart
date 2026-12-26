import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/cluster_control_info.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/find_my_vehicle_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/set_cluster_brightness_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/set_turn_signal_cutoff_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/watch_cluster_control_use_case.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/cluster_control_cubit.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/cluster_control_action.dart';

import '../../../../widget/helpers/test_app.dart';

class _Watch extends Mock implements WatchClusterControlUseCase {}

class _Find extends Mock implements FindMyVehicleUseCase {}

class _Brightness extends Mock implements SetClusterBrightnessUseCase {}

class _Cutoff extends Mock implements SetTurnSignalCutoffUseCase {}

const _failure = Failure(messageKey: 'error.key', type: FailureType.bluetooth);

void main() {
  setUpAll(loadTestTranslations);

  late _Watch watch;
  late _Find find;
  late _Brightness brightness;
  late _Cutoff cutoff;
  late StreamController<ClusterControlInfo> infos;

  const readyInfo = ClusterControlInfo(
    model: VehicleModel.jupiterU279,
    connected: true,
    turnSignalCutoff: true,
    level: 3,
  );

  setUp(() {
    watch = _Watch();
    find = _Find();
    brightness = _Brightness();
    cutoff = _Cutoff();
    infos = StreamController.broadcast();
    when(() => watch()).thenAnswer((_) => infos.stream);
    when(() => find()).thenAnswer((_) async => const Right(true));
    when(
      () => brightness(level: any(named: 'level')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => cutoff(enabled: any(named: 'enabled')),
    ).thenAnswer((_) async => const Right(null));
  });

  tearDown(() => infos.close());

  ClusterControlCubit build() => ClusterControlCubit(
    watchClusterControl: watch,
    findMyVehicle: find,
    setClusterBrightness: brightness,
    setTurnSignalCutoff: cutoff,
  );

  blocTest<ClusterControlCubit, ClusterControlState>(
    'watches info and triggers Find my vehicle',
    build: build,
    act: (cubit) async {
      cubit.start();
      infos.add(readyInfo);
      await pumpEventQueue();
      await cubit.findMe();
    },
    expect: () => const [
      ClusterControlState(info: readyInfo),
      ClusterControlState(
        info: readyInfo,
        action: ClusterControlAction.finding,
      ),
      ClusterControlState(info: readyInfo, findSent: true),
    ],
  );

  blocTest<ClusterControlCubit, ClusterControlState>(
    'blocks brightness until cutoff is chosen and forwards both actions',
    build: build,
    seed: () => const ClusterControlState(
      info: ClusterControlInfo(
        model: VehicleModel.jupiterU279,
        connected: true,
      ),
    ),
    act: (cubit) async {
      await cubit.setBrightness(level: 4);
      await cubit.setTurnSignalCutoff(enabled: true);
    },
    expect: () => const [
      ClusterControlState(
        info: ClusterControlInfo(
          model: VehicleModel.jupiterU279,
          connected: true,
        ),
        action: ClusterControlAction.cutoff,
      ),
      ClusterControlState(
        info: ClusterControlInfo(
          model: VehicleModel.jupiterU279,
          connected: true,
        ),
      ),
    ],
    verify: (_) {
      verifyNever(() => brightness(level: any(named: 'level')));
      verify(() => cutoff(enabled: true)).called(1);
    },
  );

  blocTest<ClusterControlCubit, ClusterControlState>(
    'reports brightness write failures',
    build: build,
    setUp: () => when(
      () => brightness(level: 4),
    ).thenAnswer((_) async => const Left(_failure)),
    seed: () => const ClusterControlState(info: readyInfo),
    act: (cubit) => cubit.setBrightness(level: 4),
    expect: () => const [
      ClusterControlState(
        info: readyInfo,
        action: ClusterControlAction.brightness,
      ),
      ClusterControlState(info: readyInfo, failure: _failure),
    ],
  );
}
