// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:auto_route/auto_route.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/composition/care_summary_card.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/presentation/bloc/care_bloc.dart';
import 'package:saddle/features/care/presentation/enums/care_view_status.dart';

import '../../helpers/test_app.dart';

class _MockCareBloc extends MockBloc<CareEvent, CareState>
    implements CareBloc {}

void main() {
  setUpAll(loadTestTranslations);

  testWidgets('shows the most urgent care item and opens the care tab', (
    tester,
  ) async {
    final bloc = _MockCareBloc();
    whenListen(
      bloc,
      const Stream<CareState>.empty(),
      initialState: CareState(
        status: CareViewStatus.ready,
        snapshot: const CareSnapshot(
          records: [
            CareRecord(
              item: CareItem.engineOil,
              everyKm: 1000,
              doneOdometerTenths: 10000,
            ),
          ],
          liveOdometerTenths: 14280,
        ),
        now: () => DateTime.utc(2025),
      ),
    );
    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: 'Home',
          path: '/',
          initial: true,
          builder: (_, _) => Scaffold(
            body: BlocProvider<CareBloc>.value(
              value: bloc,
              child: const CareSummaryCard(),
            ),
          ),
        ),
        NamedRouteDef(
          name: CareRoute.name,
          path: '/care',
          builder: (_, _) => const Text('care page', key: Key('care_page')),
        ),
      ],
    );
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pumpAndSettle();
    expect(find.text('All good'), findsOneWidget);
    expect(find.text('Engine oil: 572 km left'), findsOneWidget);
    expect(find.bySemanticsIdentifier('dashboard_care'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dashboard_care')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care_page')), findsOneWidget);
    handle.dispose();
  });
}
