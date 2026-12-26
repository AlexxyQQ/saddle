// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/composition/navigation_card.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/core/services/vehicle/domain/entities/nav_step.dart';
import 'package:saddle/core/services/vehicle/domain/enums/maneuver.dart';
import 'package:saddle/features/navigation/domain/entities/geo_point.dart';
import 'package:saddle/features/navigation/domain/entities/guidance_snapshot.dart';
import 'package:saddle/features/navigation/domain/entities/place.dart';
import 'package:saddle/features/navigation/domain/enums/guidance_status.dart';
import 'package:saddle/features/navigation/domain/usecases/stop_guidance_use_case.dart';
import 'package:saddle/features/navigation/domain/usecases/watch_guidance_use_case.dart';
import 'package:saddle/features/navigation/presentation/bloc/navigation_card_cubit.dart';

import '../../helpers/test_app.dart';

class _Watch extends Mock implements WatchGuidanceUseCase {}

class _Stop extends Mock implements StopGuidanceUseCase {}

void main() {
  const patan = Place(
    name: 'Patan Durbar Square',
    point: GeoPoint(latitude: 27.67, longitude: 85.32),
  );
  const step = NavStep(
    distanceToTurnM: 240,
    etaSeconds: 600,
    distanceLeftM: 2400,
    maneuver: Maneuver.left,
    instruction: 'Turn left',
  );

  late _Stop stop;
  late NavigationCardCubit cubit;

  setUpAll(loadTestTranslations);

  Future<void> pump(WidgetTester tester, GuidanceSnapshot guidance) async {
    stop = _Stop();
    when(() => stop()).thenAnswer((_) async {});
    final watch = _Watch();
    when(() => watch()).thenAnswer((_) => Stream.value(guidance));
    cubit = NavigationCardCubit(watchGuidance: watch, stopGuidance: stop)
      ..watch();
    addTearDown(cubit.close);
    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: 'Home',
          path: '/',
          initial: true,
          builder: (_, _) => Scaffold(
            body: BlocProvider<NavigationCardCubit>.value(
              value: cubit,
              child: const NavigationCard(),
            ),
          ),
        ),
        NamedRouteDef(
          name: NavigationRoute.name,
          path: '/navigation',
          builder: (_, _) =>
              const Text('navigation page', key: Key('navigation_page')),
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pumpAndSettle();
  }

  testWidgets('idle card invites a search and opens the screen', (
    tester,
  ) async {
    await pump(tester, const GuidanceSnapshot());
    expect(find.text('Search a place or drop a pin'), findsOneWidget);
    expect(find.byKey(const Key('dashboard_navigate_stop')), findsNothing);
    await tester.tap(find.byKey(const Key('dashboard_navigate')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('navigation_page')), findsOneWidget);
  });

  testWidgets('active card shows the destination and stops guidance', (
    tester,
  ) async {
    await pump(
      tester,
      const GuidanceSnapshot(
        status: GuidanceStatus.guiding,
        destination: patan,
        step: step,
      ),
    );
    expect(find.text('Patan Durbar Square'), findsOneWidget);
    expect(find.textContaining('On route'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dashboard_navigate_stop')));
    verify(() => stop()).called(1);
  });

  testWidgets('a trouble state is spelled out on the card', (tester) async {
    await pump(
      tester,
      const GuidanceSnapshot(
        status: GuidanceStatus.noData,
        destination: patan,
        step: step,
      ),
    );
    expect(
      find.textContaining('No connection. Following the last route.'),
      findsOneWidget,
    );
  });
}
