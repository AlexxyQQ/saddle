import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/entities/ride_detail.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_basemap_cubit.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_detail_bloc.dart';
import 'package:saddle/features/analytics/presentation/enums/ride_detail_status.dart';
import 'package:saddle/features/analytics/presentation/views/screens/ride_detail_screen.dart';

import '../../../../../../unit/features/analytics/helpers/analytics_fixture.dart';
import '../../../../../helpers/mock_ride_basemap_cubit.dart';
import '../../../../../helpers/test_app.dart';

class _Bloc extends MockBloc<RideDetailEvent, RideDetailState>
    implements RideDetailBloc {}

void main() {
  setUpAll(loadTestTranslations);
  testWidgets('loading', (tester) async {
    final bloc = _Bloc();
    when(() => bloc.state).thenReturn(const RideDetailState());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<RideDetailBloc>.value(
          value: bloc,
          child: const RideDetailScreen(),
        ),
      ),
    );
    final control = find.byKey(const Key('ride_detail_loader'));
    expect(control, findsOneWidget);
  });
  testWidgets('empty', (tester) async {
    final bloc = _Bloc();
    when(() => bloc.state).thenReturn(
      RideDetailState(
        status: RideDetailStatus.ready,
        detail: RideDetail(
          record: AnalyticsFixture.ride,
          samples: const [],
          turns: const [],
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<RideDetailBloc>.value(
          value: bloc,
          child: const RideDetailScreen(),
        ),
      ),
    );
    final control = find.byKey(const Key('ride_speed'));
    expect(control, findsOneWidget);
    expect(find.text('No speed samples for this ride.'), findsOneWidget);
  });
  testWidgets('failure dispatches retry', (tester) async {
    final bloc = _Bloc();
    when(() => bloc.state).thenReturn(
      const RideDetailState(
        id: 8,
        status: RideDetailStatus.failure,
        failure: Failure.unknown(),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<RideDetailBloc>.value(
          value: bloc,
          child: const RideDetailScreen(),
        ),
      ),
    );
    final control = find.byKey(const Key('ride_detail_retry'));
    expect(control, findsOneWidget);
    await tester.tap(control);
    verify(() => bloc.add(const RideDetailStarted(8))).called(1);
  });
  testWidgets('data', (tester) async {
    final bloc = _Bloc();
    when(() => bloc.state).thenReturn(
      RideDetailState(
        status: RideDetailStatus.ready,
        detail: RideDetail(
          record: AnalyticsFixture.ride,
          samples: [
            AnalyticsFixture.samples.first.copyWith(
              latitude: 27.7,
              longitude: 85.3,
            ),
            AnalyticsFixture.samples.last.copyWith(
              latitude: 27.71,
              longitude: 85.31,
            ),
          ],
          turns: AnalyticsFixture.turns,
        ),
      ),
    );
    final basemap = MockRideBasemapCubit();
    when(() => basemap.state).thenReturn(const RideBasemapState());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MultiBlocProvider(
          providers: [
            BlocProvider<RideDetailBloc>.value(value: bloc),
            BlocProvider<RideBasemapCubit>.value(value: basemap),
          ],
          child: const RideDetailScreen(),
        ),
      ),
    );
    final route = tester.widget<PolylineLayer>(
      find.byWidgetPredicate((widget) => widget is PolylineLayer),
    );
    expect(route.polylines.single.points.length, 2);
    final playback = find.byKey(const Key('ride_playback_toggle'));
    await tester.ensureVisible(playback);
    await tester.pumpAndSettle();
    await tester.tap(playback);
    await tester.pump();
    expect(
      find.descendant(of: playback, matching: find.byIcon(Icons.pause)),
      findsOneWidget,
    );
    await tester.tap(playback);
    await tester.pump();
    expect(
      find.descendant(of: playback, matching: find.byIcon(Icons.play_arrow)),
      findsOneWidget,
    );
    final control = find.byKey(const Key('ride_detail_content'));
    expect(control, findsOneWidget);
  });
}
