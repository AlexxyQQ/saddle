import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/enums/ride_period.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_rides_use_case.dart';
import 'package:saddle/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:saddle/features/analytics/presentation/enums/analytics_view_status.dart';

import '../../helpers/analytics_fixture.dart';

class _WatchRides extends Mock implements WatchRidesUseCase {}

void main() {
  final watchRides = _WatchRides();
  AnalyticsBloc build() => AnalyticsBloc(watchRides: watchRides);

  blocTest<AnalyticsBloc, AnalyticsState>(
    'stored rides feed the stats',
    build: build,
    setUp: () => when(
      () => watchRides(),
    ).thenAnswer((_) => Stream.value([AnalyticsFixture.ride])),
    act: (bloc) => bloc.add(const AnalyticsStarted()),
    verify: (bloc) {
      expect(bloc.state.status, AnalyticsViewStatus.ready);
      expect(bloc.state.rides, [AnalyticsFixture.ride]);
    },
  );
  blocTest<AnalyticsBloc, AnalyticsState>(
    'a load failure reaches the retry screen',
    build: build,
    setUp: () => when(() => watchRides()).thenAnswer(
      (_) => Stream<List<RideRecord>>.error(const Failure.unknown()),
    ),
    act: (bloc) => bloc.add(const AnalyticsStarted()),
    verify: (bloc) {
      expect(bloc.state.status, AnalyticsViewStatus.failure);
      expect(bloc.state.failure, const Failure.unknown());
    },
  );
  blocTest<AnalyticsBloc, AnalyticsState>(
    'the selected period is kept',
    build: build,
    act: (bloc) => bloc.add(const AnalyticsPeriodChanged(RidePeriod.month)),
    verify: (bloc) => expect(bloc.state.period, RidePeriod.month),
  );
}
