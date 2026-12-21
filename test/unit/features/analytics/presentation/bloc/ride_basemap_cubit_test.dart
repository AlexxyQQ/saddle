import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/entities/map_tile_source.dart';
import 'package:saddle/features/analytics/domain/usecases/get_map_tile_source_use_case.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_basemap_cubit.dart';

class _GetSource extends Mock implements GetMapTileSourceUseCase {}

void main() {
  const live = MapTileSource(urlTemplate: 'live', minZoom: 0, maxZoom: 14);
  const bundled = MapTileSource(
    urlTemplate: 'bundled',
    minZoom: 0,
    maxZoom: 14,
    live: false,
  );
  late _GetSource getSource;

  setUp(() => getSource = _GetSource());

  void run(void Function(FakeAsync async, RideBasemapCubit cubit) body) =>
      fakeAsync((async) {
        final cubit = RideBasemapCubit(getMapTileSource: getSource);
        body(async, cubit);
        unawaited(cubit.close());
        async.flushMicrotasks();
        expect(async.pendingTimers, isEmpty);
      });

  void answer(Either<Failure, MapTileSource> result) =>
      when(getSource.call).thenAnswer((_) async => result);

  test('a live source needs no backup', () {
    answer(const Right(live));
    run((async, cubit) {
      unawaited(cubit.load());
      async.flushMicrotasks();
      expect(cubit.state, const RideBasemapState(source: live));
    });
  });

  test('a bundled source shows the backup and recovers on its own', () {
    answer(const Right(bundled));
    run((async, cubit) {
      unawaited(cubit.load());
      async.flushMicrotasks();
      expect(
        cubit.state,
        const RideBasemapState(source: bundled, backup: true),
      );

      answer(const Right(live));
      async.elapse(RideBasemapCubit.retryStep);
      expect(
        cubit.state,
        const RideBasemapState(source: live, backup: true, revision: 1),
      );
    });
  });

  test('a failure still shows the backup', () {
    answer(const Left(Failure.unknown()));
    run((async, cubit) {
      unawaited(cubit.load());
      async.flushMicrotasks();
      expect(cubit.state, const RideBasemapState(backup: true));
    });
  });

  test('many failed tiles cause one retry, then a longer wait', () {
    answer(const Right(live));
    run((async, cubit) {
      unawaited(cubit.load());
      async.flushMicrotasks();
      cubit
        ..tilesFailed()
        ..tilesFailed()
        ..tilesFailed();
      expect(cubit.state.backup, isTrue);

      async.elapse(RideBasemapCubit.retryStep);
      expect(cubit.state.revision, 1);

      cubit.tilesFailed();
      async.elapse(RideBasemapCubit.retryStep);
      expect(cubit.state.revision, 1);
      async.elapse(RideBasemapCubit.retryStep);
      expect(cubit.state.revision, 2);
    });
  });

  test('nothing is emitted after closing', () {
    answer(const Right(live));
    run((async, cubit) {
      unawaited(cubit.load());
      unawaited(cubit.close());
      async.flushMicrotasks();
      cubit.tilesFailed();
      expect(cubit.state, const RideBasemapState());
    });
  });
}
