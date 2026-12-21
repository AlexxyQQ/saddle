import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/enums/ride_location_state.dart';
import 'package:saddle/features/analytics/domain/entities/ride_track.dart';
import 'package:saddle/features/analytics/domain/usecases/add_sample_rides_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/delete_sample_rides_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/export_rides_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/get_record_rides_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/set_record_rides_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_recording_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_rides_use_case.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_actions_bloc.dart';
import 'package:saddle/features/analytics/presentation/enums/analytics_notice.dart';

import '../../helpers/analytics_fixture.dart';

class _WatchRides extends Mock implements WatchRidesUseCase {}

class _WatchRecording extends Mock implements WatchRecordingUseCase {}

class _GetRecordRides extends Mock implements GetRecordRidesUseCase {}

class _SetRecordRides extends Mock implements SetRecordRidesUseCase {}

class _ExportRides extends Mock implements ExportRidesUseCase {}

class _AddSampleRides extends Mock implements AddSampleRidesUseCase {}

class _DeleteSampleRides extends Mock implements DeleteSampleRidesUseCase {}

void main() {
  late _WatchRides watchRides;
  late _WatchRecording watchRecording;
  late _GetRecordRides getRecordRides;
  late _SetRecordRides setRecordRides;
  late _ExportRides exportRides;
  late _AddSampleRides addSamples;
  late _DeleteSampleRides deleteSamples;

  setUp(() {
    watchRides = _WatchRides();
    watchRecording = _WatchRecording();
    getRecordRides = _GetRecordRides();
    setRecordRides = _SetRecordRides();
    exportRides = _ExportRides();
    addSamples = _AddSampleRides();
    deleteSamples = _DeleteSampleRides();
    when(() => getRecordRides()).thenAnswer((_) async => const Right(true));
    when(() => watchRides()).thenAnswer(
      (_) => Stream.value([AnalyticsFixture.ride.copyWith(demo: true)]),
    );
    when(() => watchRecording()).thenAnswer((_) => Stream.value(true));
    when(
      () => watchRecording.watchLocation(),
    ).thenAnswer((_) => Stream.value(RideLocationState.fixed));
    when(
      () => watchRecording.watchTrack(),
    ).thenAnswer((_) => Stream.value(const RideTrack(distanceM: 1500)));
  });

  RideActionsBloc build() => RideActionsBloc(
    watchRides: watchRides,
    watchRecording: watchRecording,
    getRecordRides: getRecordRides,
    setRecordRides: setRecordRides,
    exportRides: exportRides,
    addSamples: addSamples,
    deleteSamples: deleteSamples,
  );

  blocTest<RideActionsBloc, RideActionsState>(
    'the live ride reaches the recording banner',
    build: build,
    act: (bloc) => bloc.add(const RideActionsStarted()),
    verify: (bloc) {
      expect(bloc.state.recording, isTrue);
      expect(bloc.state.location, RideLocationState.fixed);
      expect(bloc.state.recordingDistanceKm, 1.5);
      expect(bloc.state.hasSamples, isTrue);
    },
  );
  blocTest<RideActionsBloc, RideActionsState>(
    'a settings load failure is reported',
    build: build,
    setUp: () => when(
      () => getRecordRides(),
    ).thenAnswer((_) async => const Left(Failure.unknown())),
    act: (bloc) => bloc.add(const RideActionsStarted()),
    verify: (bloc) => expect(bloc.state.failure, const Failure.unknown()),
  );
  blocTest<RideActionsBloc, RideActionsState>(
    'a failed recording toggle is rolled back',
    build: build,
    setUp: () => when(
      () => setRecordRides(enabled: false),
    ).thenAnswer((_) async => const Left(Failure.unknown())),
    act: (bloc) => bloc.add(const RideActionsRecordRidesChanged(false)),
    expect: () => const [
      RideActionsState(recordRides: false),
      RideActionsState(failure: Failure.unknown()),
    ],
  );
  blocTest<RideActionsBloc, RideActionsState>(
    'an empty export shows a notice',
    build: build,
    setUp: () =>
        when(() => exportRides()).thenAnswer((_) async => const Right(false)),
    act: (bloc) => bloc.add(const RideActionsExportRequested()),
    expect: () => const [
      RideActionsState(exporting: true),
      RideActionsState(notice: AnalyticsNotice.exportEmpty),
    ],
  );
  blocTest<RideActionsBloc, RideActionsState>(
    'a failed sample import is reported',
    build: build,
    setUp: () => when(
      () => addSamples(),
    ).thenAnswer((_) async => const Left(Failure.unknown())),
    act: (bloc) => bloc.add(const RideActionsSamplesAdded()),
    expect: () => const [
      RideActionsState(),
      RideActionsState(failure: Failure.unknown()),
    ],
  );
}
