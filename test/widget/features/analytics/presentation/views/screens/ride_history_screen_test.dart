import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/generic/presentation/bloc/paged_list_bloc.dart';
import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/enums/ride_sort.dart';
import 'package:saddle/features/analytics/domain/params/ride_filter.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_actions_bloc.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_history_bloc.dart';
import 'package:saddle/features/analytics/presentation/views/screens/ride_history_screen.dart';

import '../../../../../../unit/features/analytics/helpers/analytics_fixture.dart';
import '../../../../../helpers/test_app.dart';

class _History extends MockBloc<PagedListEvent, RideHistoryState>
    implements RideHistoryBloc {}

class _Actions extends MockBloc<RideActionsEvent, RideActionsState>
    implements RideActionsBloc {}

void main() {
  setUpAll(loadTestTranslations);

  late _History history;
  late _Actions actions;

  setUp(() {
    history = _History();
    actions = _Actions();
    when(() => actions.state).thenReturn(const RideActionsState());
  });

  RideHistoryState loaded({
    required List<RideRecord> items,
    RideFilter query = const RideFilter(),
  }) => RideHistoryState(
    query: query,
    status: PagedStatus.idle,
    items: items,
    hasMore: false,
    hasLoaded: true,
  );

  Future<void> pump(
    WidgetTester tester, {
    required RideHistoryState state,
    ThemeData? theme,
  }) async {
    when(() => history.state).thenReturn(state);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<RideHistoryBloc>.value(value: history),
          BlocProvider<RideActionsBloc>.value(value: actions),
        ],
        child: MaterialApp(
          theme: theme ?? AppTheme.light,
          home: const RideHistoryScreen(),
        ),
      ),
    );
  }

  testWidgets('loading', (tester) async {
    await pump(tester, state: const RideHistoryState(query: RideFilter()));
    expect(find.byKey(const Key('ride_history_loader')), findsOneWidget);
  });

  testWidgets('empty explains that rides record automatically', (tester) async {
    await pump(tester, state: loaded(items: const []));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ride_history_empty')), findsOneWidget);
    expect(
      find.text('Rides record automatically while your scooter is connected.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ride_history_clear_filters')), findsNothing);
  });

  testWidgets('an empty filtered list offers to clear the filters', (
    tester,
  ) async {
    await pump(
      tester,
      state: loaded(items: const [], query: const RideFilter(starred: true)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ride_history_clear_filters')));
    verify(
      () => history.add(const PagedListQueryChanged(RideFilter())),
    ).called(1);
  });

  testWidgets('failure dispatches retry', (tester) async {
    await pump(
      tester,
      state: const RideHistoryState(
        query: RideFilter(),
        status: PagedStatus.idle,
        failure: Failure.unknown(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ride_history_retry')));
    verify(() => history.add(const PagedListRefreshed())).called(1);
  });

  testWidgets('rides are grouped under one header per day', (tester) async {
    final first = AnalyticsFixture.ride;
    const day = Duration(days: 1);
    await pump(
      tester,
      state: loaded(
        items: [
          first,
          first.copyWith(id: 2),
          first.copyWith(
            id: 3,
            summary: first.summary.copyWith(
              start: first.summary.start - day.inMilliseconds,
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ride_tile_1')), findsOneWidget);
    expect(find.byKey(const Key('ride_history_day_0')), findsOneWidget);
    expect(find.byKey(const Key('ride_history_day_1')), findsNothing);
    expect(find.byKey(const Key('ride_history_day_2')), findsOneWidget);
    expect(find.byKey(const Key('ride_history_recording')), findsNothing);
  });

  testWidgets('sorting by distance drops the day headers', (tester) async {
    await pump(
      tester,
      state: loaded(
        items: [AnalyticsFixture.ride],
        query: const RideFilter(sort: RideSort.longest),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ride_history_day_0')), findsNothing);
  });

  testWidgets('a live ride shows the recording banner', (tester) async {
    when(() => actions.state).thenReturn(
      const RideActionsState(recording: true, recordingDistanceM: 1500),
    );
    await pump(tester, state: loaded(items: [AnalyticsFixture.ride]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ride_history_recording')), findsOneWidget);
    expect(find.text('1.5 km'), findsOneWidget);
  });

  testWidgets('the overflow menu holds the secondary actions', (tester) async {
    await pump(tester, state: loaded(items: [AnalyticsFixture.ride]));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ride_actions_export')), findsNothing);
    await tester.tap(find.byKey(const Key('ride_history_menu')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ride_actions_record')), findsOneWidget);
    expect(find.byKey(const Key('ride_actions_samples')), findsOneWidget);
    await tester.tap(find.byKey(const Key('ride_actions_export')));
    await tester.pumpAndSettle();
    verify(() => actions.add(const RideActionsExportRequested())).called(1);
    expect(find.byKey(const Key('ride_actions_export')), findsNothing);
  });

  testWidgets('filter choices build on each other', (tester) async {
    await pump(tester, state: loaded(items: [AnalyticsFixture.ride]));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ride_history_filter')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ride_filters_starred')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('ride_filters_sort_longest')));
    await tester.pumpAndSettle();
    verify(
      () => history.add(
        const PagedListQueryChanged(
          RideFilter(starred: true, sort: RideSort.longest),
        ),
      ),
    ).called(1);
  });

  for (final (name, size, scale) in [
    ('a small phone with large text', const Size(320, 568), 2.0),
    ('a tablet', const Size(1280, 800), 1.0),
  ]) {
    testWidgets('the list fits $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      when(() => actions.state).thenReturn(
        const RideActionsState(recording: true, recordingDistanceM: 123400),
      );
      await pump(
        tester,
        state: loaded(items: [AnalyticsFixture.ride]),
        theme: AppTheme.dark,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byKey(const Key('ride_tile_1'))).width,
        lessThanOrEqualTo(720),
      );
    });
  }
}
