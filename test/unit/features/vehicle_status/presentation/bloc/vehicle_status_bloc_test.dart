import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_status/domain/entities/vehicle_status.dart';
import 'package:saddle/features/vehicle_status/domain/usecases/reset_status_session_use_case.dart';
import 'package:saddle/features/vehicle_status/domain/usecases/watch_vehicle_status_use_case.dart';
import 'package:saddle/features/vehicle_status/presentation/bloc/vehicle_status_bloc.dart';
import 'package:saddle/features/vehicle_status/presentation/enums/vehicle_status_load.dart';

class _MockWatchVehicleStatusUseCase extends Mock
    implements WatchVehicleStatusUseCase {}

class _MockResetStatusSessionUseCase extends Mock
    implements ResetStatusSessionUseCase {}

void main() {
  late _MockWatchVehicleStatusUseCase watchStatus;
  late _MockResetStatusSessionUseCase resetSession;

  const liveStatus = VehicleStatus(
    model: VehicleModel.apacheRr310,
    link: VehicleLinkStatus.connected,
    telemetry: VehicleTelemetry(speedKmh: 54, rpm: 4800),
    maxLeanAngle: 26,
  );

  setUp(() {
    watchStatus = _MockWatchVehicleStatusUseCase();
    resetSession = _MockResetStatusSessionUseCase();
  });

  VehicleStatusBloc buildBloc() =>
      VehicleStatusBloc(watchStatus: watchStatus, resetSession: resetSession);

  group('VehicleStatusBloc', () {
    blocTest<VehicleStatusBloc, VehicleStatusState>(
      'transitions from loading to ready when status emits',
      build: () {
        when(() => watchStatus()).thenAnswer((_) => Stream.value(liveStatus));
        return buildBloc();
      },
      act: (bloc) => bloc.add(const VehicleStatusStarted()),
      expect: () => [
        const VehicleStatusState(),
        const VehicleStatusState(
          load: VehicleStatusLoad.ready,
          status: liveStatus,
        ),
      ],
    );

    blocTest<VehicleStatusBloc, VehicleStatusState>(
      'emits failure load state when stream errors before ready',
      build: () {
        when(() => watchStatus()).thenAnswer(
          (_) => Stream<VehicleStatus>.error(const Failure.unknown()),
        );
        return buildBloc();
      },
      act: (bloc) => bloc.add(const VehicleStatusStarted()),
      expect: () => [
        const VehicleStatusState(),
        const VehicleStatusState(
          load: VehicleStatusLoad.failure,
          failure: Failure.unknown(),
        ),
      ],
    );

    blocTest<VehicleStatusBloc, VehicleStatusState>(
      'keeps ready load state when stream errors after data arrived',
      build: () {
        final controller = StreamController<VehicleStatus>()
          ..add(liveStatus)
          ..addError(const Failure.unknown());
        unawaited(controller.close());
        when(() => watchStatus()).thenAnswer((_) => controller.stream);
        return buildBloc();
      },
      act: (bloc) => bloc.add(const VehicleStatusStarted()),
      expect: () => [
        const VehicleStatusState(),
        const VehicleStatusState(
          load: VehicleStatusLoad.ready,
          status: liveStatus,
        ),
        const VehicleStatusState(
          load: VehicleStatusLoad.ready,
          status: liveStatus,
          failure: Failure.unknown(),
        ),
      ],
    );

    blocTest<VehicleStatusBloc, VehicleStatusState>(
      'dispatches session reset and surfaces failure if reset fails',
      build: () {
        when(
          () => resetSession(),
        ).thenAnswer((_) async => const Left(Failure.unknown()));
        return buildBloc();
      },
      seed: () => const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: liveStatus,
      ),
      act: (bloc) => bloc.add(const VehicleStatusSessionReset()),
      expect: () => [
        const VehicleStatusState(
          load: VehicleStatusLoad.ready,
          status: liveStatus,
          failure: Failure.unknown(),
        ),
      ],
      verify: (_) {
        verify(() => resetSession()).called(1);
      },
    );

    blocTest<VehicleStatusBloc, VehicleStatusState>(
      'clears previous failure when session reset succeeds',
      build: () {
        when(() => resetSession()).thenAnswer((_) async => const Right(null));
        return buildBloc();
      },
      seed: () => const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: liveStatus,
        failure: Failure.unknown(),
      ),
      act: (bloc) => bloc.add(const VehicleStatusSessionReset()),
      expect: () => [
        const VehicleStatusState(
          load: VehicleStatusLoad.ready,
          status: liveStatus,
        ),
      ],
    );
  });
}
