import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/presentation/bloc/analytics_bloc.dart';
import 'package:saddle/features/analytics/presentation/enums/analytics_view_status.dart';
import 'package:saddle/features/analytics/presentation/views/screens/analytics_screen.dart';

import '../../../../../../unit/features/analytics/helpers/analytics_fixture.dart';
import '../../../../../helpers/test_app.dart';

class _Bloc extends MockBloc<AnalyticsEvent, AnalyticsState>
    implements AnalyticsBloc {}

void main() {
  setUpAll(loadTestTranslations);
  testWidgets('loading', (tester) async {
    final bloc = _Bloc();
    when(() => bloc.state).thenReturn(const AnalyticsState());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AnalyticsBloc>.value(
          value: bloc,
          child: const AnalyticsScreen(),
        ),
      ),
    );
    final control = find.byKey(const Key('analytics_loader'));
    expect(control, findsOneWidget);
  });
  testWidgets('empty', (tester) async {
    final bloc = _Bloc();
    when(
      () => bloc.state,
    ).thenReturn(const AnalyticsState(status: AnalyticsViewStatus.ready));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AnalyticsBloc>.value(
          value: bloc,
          child: const AnalyticsScreen(),
        ),
      ),
    );
    final control = find.byKey(const Key('analytics_empty'));
    expect(control, findsOneWidget);
  });
  testWidgets('failure dispatches retry', (tester) async {
    final bloc = _Bloc();
    when(() => bloc.state).thenReturn(
      const AnalyticsState(
        status: AnalyticsViewStatus.failure,
        failure: Failure.unknown(),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AnalyticsBloc>.value(
          value: bloc,
          child: const AnalyticsScreen(),
        ),
      ),
    );
    final control = find.byKey(const Key('analytics_retry'));
    expect(control, findsOneWidget);
    await tester.tap(control);
    verify(() => bloc.add(const AnalyticsStarted())).called(1);
  });
  testWidgets('data', (tester) async {
    final bloc = _Bloc();
    when(() => bloc.state).thenReturn(
      AnalyticsState(
        status: AnalyticsViewStatus.ready,
        rides: [AnalyticsFixture.ride],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<AnalyticsBloc>.value(
          value: bloc,
          child: const AnalyticsScreen(),
        ),
      ),
    );
    expect(find.byKey(const Key('analytics_content')), findsOneWidget);
    expect(find.byKey(const Key('analytics_empty')), findsNothing);
  });
}
