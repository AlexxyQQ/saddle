import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/analytics/domain/entities/ride_detail.dart';
import 'package:saddle/features/analytics/domain/entities/ride_record.dart';
import 'package:saddle/features/analytics/domain/entities/ride_summary.dart';
import 'package:saddle/features/analytics/presentation/bloc/ride_detail_bloc.dart';
import 'package:saddle/features/analytics/presentation/enums/ride_detail_status.dart';
import 'package:saddle/features/analytics/presentation/views/screens/ride_detail_screen.dart';
import 'package:saddle/features/analytics/presentation/views/widgets/ride_tile.dart';

import '../../../../../helpers/test_app.dart';

class _Bloc extends MockBloc<RideDetailEvent, RideDetailState>
    implements RideDetailBloc {}

void main() {
  setUpAll(loadTestTranslations);

  final at = DateTime(2026, 12, 19, 9).millisecondsSinceEpoch;
  final ride = RideRecord(
    id: 3,
    demo: false,
    unconnected: true,
    summary: RideSummary(
      start: at,
      end: at,
      distanceM: 12400,
      durationS: 0,
      movingS: 0,
      maxSpeedKmh: 0,
      avgMovingSpeedKmh: 0,
      speedBandS: const [],
      hourS: const [],
      odometerStartTenths: 10000,
      odometerEndTenths: 10124,
      odometerM: 12400,
    ),
  );

  Future<void> pumpTile(WidgetTester tester, RideRecord record) =>
      tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: RideTile(ride: record, locale: 'en_US'),
          ),
        ),
      );

  testWidgets('a history tile names it and hides the duration', (tester) async {
    await pumpTile(tester, ride);

    expect(find.text('Unconnected ride'), findsOneWidget);
    expect(find.textContaining('12.4 km'), findsOneWidget);
    expect(find.textContaining('0 sec'), findsNothing);
    expect(find.textContaining('0 s'), findsNothing);
    expect(find.byIcon(Icons.link_off_rounded), findsOneWidget);
  });

  testWidgets('a renamed history tile keeps the unconnected mark', (
    tester,
  ) async {
    await pumpTile(tester, ride.copyWith(name: 'Errands'));

    expect(find.text('Errands'), findsOneWidget);
    expect(find.textContaining('Unconnected ride'), findsOneWidget);
  });

  testWidgets('the detail shows a summary without map or charts', (
    tester,
  ) async {
    final bloc = _Bloc();
    whenListen(
      bloc,
      const Stream<RideDetailState>.empty(),
      initialState: RideDetailState(
        status: RideDetailStatus.ready,
        detail: RideDetail(record: ride, samples: const [], turns: const []),
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: BlocProvider<RideDetailBloc>.value(
          value: bloc,
          child: const RideDetailScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ride_unconnected_note')), findsOneWidget);
    expect(find.text('ODOMETER AT START'), findsOneWidget);
    expect(find.text('ODOMETER AT END'), findsOneWidget);
    expect(find.byKey(const Key('ride_speed')), findsNothing);
    expect(find.text('DURATION'), findsNothing);
    expect(find.text('TOP SPEED'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
