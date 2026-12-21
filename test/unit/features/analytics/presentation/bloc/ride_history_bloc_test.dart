import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/generic/presentation/bloc/paged_list_bloc.dart';
import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/params/ride_filter.dart';
import 'package:saddle/features/analytics/domain/usecases/get_rides_page_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_rides_use_case.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_history_bloc.dart';

import '../../helpers/analytics_fixture.dart';

class _GetRidesPage extends Mock implements GetRidesPageUseCase {}

class _WatchRides extends Mock implements WatchRidesUseCase {}

void main() {
  late _GetRidesPage getPage;
  late _WatchRides watchRides;
  final rides = [
    for (var id = 1; id <= 30; id++) AnalyticsFixture.ride.copyWith(id: id),
  ];

  setUp(() {
    getPage = _GetRidesPage();
    watchRides = _WatchRides();
  });

  RideHistoryBloc build() =>
      RideHistoryBloc(getPage: getPage, watchRides: watchRides);

  void stubPage({
    required PageRequest page,
    required List<RideRecord> items,
    required bool hasMore,
  }) => when(
    () => getPage(page: page, filter: const RideFilter()),
  ).thenAnswer((_) async => Right(PageResult(items: items, hasMore: hasMore)));

  blocTest<RideHistoryBloc, RideHistoryState>(
    'history loads the first page',
    build: build,
    setUp: () => stubPage(
      page: const PageRequest(limit: 20),
      items: [AnalyticsFixture.ride],
      hasMore: false,
    ),
    act: (bloc) => bloc.add(const PagedListStarted()),
    expect: () => [
      isA<RideHistoryState>().having((s) => s.isLoadingFirst, 'loading', true),
      isA<RideHistoryState>().having((s) => s.items, 'rides', [
        AnalyticsFixture.ride,
      ]),
    ],
  );
  blocTest<RideHistoryBloc, RideHistoryState>(
    'a stored ride change reloads every loaded page',
    build: build,
    setUp: () {
      stubPage(
        page: const PageRequest(limit: 40),
        items: rides,
        hasMore: false,
      );
      when(() => watchRides()).thenAnswer((_) => Stream.value(rides));
    },
    seed: () => RideHistoryState(
      query: const RideFilter(),
      status: PagedStatus.idle,
      items: rides.sublist(0, 25),
      hasLoaded: true,
    ),
    act: (bloc) => bloc.add(const RideHistoryWatched()),
    verify: (bloc) {
      expect(bloc.state.items, rides);
      expect(bloc.state.hasMore, isFalse);
      expect(bloc.state.nextPage, const PageRequest(page: 3, limit: 20));
    },
  );
  blocTest<RideHistoryBloc, RideHistoryState>(
    'the first saved ride replaces the empty list',
    build: build,
    setUp: () => stubPage(
      page: const PageRequest(limit: 20),
      items: [AnalyticsFixture.ride],
      hasMore: false,
    ),
    seed: () => const RideHistoryState(
      query: RideFilter(),
      status: PagedStatus.idle,
      hasLoaded: true,
    ),
    act: (bloc) => bloc.add(const RideHistoryRidesChanged()),
    verify: (bloc) => expect(bloc.state.items, [AnalyticsFixture.ride]),
  );
  blocTest<RideHistoryBloc, RideHistoryState>(
    'a change before the first load is left to that load',
    build: build,
    act: (bloc) => bloc.add(const RideHistoryRidesChanged()),
    expect: () => <RideHistoryState>[],
    verify: (_) => verifyZeroInteractions(getPage),
  );
}
