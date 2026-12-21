import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/entities/missed_ride.dart';
import 'package:saddle/features/analytics/domain/usecases/dismiss_missed_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/mark_missed_ride_prompted_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/record_missed_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_missed_rides_use_case.dart';
import 'package:saddle/features/analytics/presentation/bloc/missed_ride_bloc.dart';

class _Watch extends Mock implements WatchMissedRidesUseCase {}

class _Mark extends Mock implements MarkMissedRidePromptedUseCase {}

class _Record extends Mock implements RecordMissedRideUseCase {}

class _Dismiss extends Mock implements DismissMissedRideUseCase {}

void main() {
  const ride = MissedRide(
    id: 1,
    bike: 'A',
    fromOdometerTenths: 10,
    toOdometerTenths: 30,
    fromT: 1,
    toT: 2,
  );
  const failure = Failure.unknown();
  late _Watch watch;
  late _Mark mark;
  late _Record record;
  late _Dismiss dismiss;

  setUp(() {
    watch = _Watch();
    mark = _Mark();
    record = _Record();
    dismiss = _Dismiss();
  });

  MissedRideBloc build() => MissedRideBloc(
    watch: watch,
    markPrompted: mark,
    record: record,
    dismiss: dismiss,
  );

  blocTest<MissedRideBloc, MissedRideState>(
    'shows pending gaps and asks about the newest',
    setUp: () => when(watch.call).thenAnswer((_) => Stream.value([ride])),
    build: build,
    act: (bloc) => bloc.add(const MissedRideStarted()),
    expect: () => [
      const MissedRideState(rides: [ride]),
    ],
    verify: (bloc) => expect(bloc.state.prompt, ride),
  );

  blocTest<MissedRideBloc, MissedRideState>(
    'a gap is only asked about once',
    setUp: () =>
        when(() => mark(id: 1)).thenAnswer((_) async => const Right(null)),
    build: build,
    seed: () => const MissedRideState(rides: [ride]),
    act: (bloc) => bloc.add(const MissedRidePrompted(1)),
    expect: () => [
      const MissedRideState(rides: [ride], shown: {1}),
    ],
    verify: (bloc) {
      expect(bloc.state.prompt, isNull);
      expect(bloc.state.isVisible, isTrue);
    },
  );

  test('an already asked gap is not asked again', () {
    final asked = MissedRideState(rides: [ride.copyWith(prompted: true)]);

    expect(asked.prompt, isNull);
  });

  late Completer<Either<Failure, void>> saving;

  blocTest<MissedRideBloc, MissedRideState>(
    'double saving records once',
    setUp: () {
      saving = Completer();
      when(() => record(id: 1)).thenAnswer((_) => saving.future);
    },
    build: build,
    seed: () => const MissedRideState(rides: [ride]),
    act: (bloc) async {
      bloc.add(const MissedRideSaved(1));
      await pumpEventQueue();
      bloc.add(const MissedRideSaved(1));
      await pumpEventQueue();
      saving.complete(const Right(null));
    },
    expect: () => [
      const MissedRideState(rides: [ride], busy: true),
      const MissedRideState(rides: [ride]),
    ],
    verify: (_) => verify(() => record(id: 1)).called(1),
  );

  blocTest<MissedRideBloc, MissedRideState>(
    'a failed discard is shown and can be retried',
    setUp: () =>
        when(() => dismiss(id: 1)).thenAnswer((_) async => const Left(failure)),
    build: build,
    seed: () => const MissedRideState(rides: [ride]),
    act: (bloc) => bloc.add(const MissedRideDiscarded(1)),
    expect: () => [
      const MissedRideState(rides: [ride], busy: true),
      const MissedRideState(rides: [ride], failure: failure),
    ],
  );

  blocTest<MissedRideBloc, MissedRideState>(
    'a broken watch is shown and starting again clears it',
    setUp: () {
      var calls = 0;
      when(watch.call).thenAnswer(
        (_) => calls++ == 0 ? Stream.error(failure) : Stream.value([ride]),
      );
    },
    build: build,
    act: (bloc) async {
      bloc.add(const MissedRideStarted());
      await pumpEventQueue();
      bloc.add(const MissedRideStarted());
    },
    expect: () => [
      const MissedRideState(failure: failure),
      const MissedRideState(),
      const MissedRideState(rides: [ride]),
    ],
  );
}
