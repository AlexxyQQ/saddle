import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/core/presentation/design/design.dart';
import 'package:saddle/features/dashboard/presentation/enums/dashboard_tab.dart';
import 'package:saddle/features/dashboard/presentation/views/widgets/dashboard_shell.dart';

import '../../helpers/test_app.dart';

void main() {
  setUpAll(loadTestTranslations);

  NamedRouteDef page(String name, String path, {bool initial = false}) =>
      NamedRouteDef(
        name: name,
        path: path,
        initial: initial,
        builder: (_, _) => Center(child: Text(name, key: Key('page_$name'))),
      );

  Future<RootStackRouter> pump(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: DashboardRoute.name,
          path: '/',
          builder: (_, _) => const DashboardShell(),
          children: [
            page(DashboardHomeRoute.name, '', initial: true),
            page(AnalyticsRoute.name, 'analytics'),
            page(CareRoute.name, 'care'),
          ],
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pumpAndSettle();
    return router;
  }

  Finder tab(DashboardTab tab) => find.byKey(Key(tab.id));

  testWidgets('a phone gets a navigation bar that switches tabs', (
    tester,
  ) async {
    await pump(tester, const Size(360, 720));
    expect(find.byKey(const Key('dashboard_navigation_bar')), findsOneWidget);
    expect(find.byKey(const Key('dashboard_rail')), findsNothing);
    expect(
      find.byKey(const Key('page_${DashboardHomeRoute.name}')),
      findsOneWidget,
    );

    await tester.tap(tab(DashboardTab.analytics));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('page_${AnalyticsRoute.name}')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<SaddleNavBar>(
            find.byKey(const Key('dashboard_navigation_bar')),
          )
          .selectedIndex,
      DashboardTab.analytics.index,
    );

    await tester.tap(tab(DashboardTab.care));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page_${CareRoute.name}')), findsOneWidget);

    await tester.tap(tab(DashboardTab.ride));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('page_${DashboardHomeRoute.name}')),
      findsOneWidget,
    );
  });

  testWidgets('a wide screen gets a navigation rail that switches tabs', (
    tester,
  ) async {
    await pump(tester, const Size(1024, 720));
    expect(find.byKey(const Key('dashboard_rail')), findsOneWidget);
    expect(find.byKey(const Key('dashboard_navigation_bar')), findsNothing);

    await tester.tap(tab(DashboardTab.care));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('page_${CareRoute.name}')), findsOneWidget);
    expect(
      tester
          .widget<SaddleNavRail>(find.byKey(const Key('dashboard_rail')))
          .selectedIndex,
      DashboardTab.care.index,
    );
  });

  testWidgets('the layout follows the width at the breakpoint', (tester) async {
    await pump(tester, const Size(DashboardShell.railWidth - 1, 720));
    expect(find.byKey(const Key('dashboard_navigation_bar')), findsOneWidget);
    await pump(tester, const Size(DashboardShell.railWidth, 720));
    expect(find.byKey(const Key('dashboard_rail')), findsOneWidget);
  });

  testWidgets('every tab is labelled and carries its semantics id', (
    tester,
  ) async {
    await pump(tester, const Size(360, 720));
    for (final value in DashboardTab.values) {
      expect(find.text(value.label), findsWidgets);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics && widget.properties.identifier == value.id,
        ),
        findsOneWidget,
      );
    }
    expect(DashboardTab.values.map((value) => value.label), [
      'Ride',
      'Rides',
      'Care',
    ]);
  });

  testWidgets('large text on a small phone does not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await pump(tester, const Size(320, 568));
    expect(tester.takeException(), isNull);
  });
}
