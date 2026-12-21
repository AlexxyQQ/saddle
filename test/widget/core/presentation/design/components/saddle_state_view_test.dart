// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/design.dart';

Widget _app(Widget child) => MaterialApp(
  theme: SaddleThemeData.build(brightness: Brightness.dark),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('retry fires', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        SaddleStateView.error(
          title: 'Could not load',
          message: 'Check your connection',
          primaryLabel: 'Retry',
          onPrimary: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Could not load'), findsOneWidget);
    await tester.tap(find.text('Retry'));
    expect(taps, 1);
  });

  testWidgets('secondary action fires and empty renders', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        SaddleStateView.empty(
          title: 'No rides',
          secondaryLabel: 'Learn more',
          onSecondary: () => taps++,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saddle_state_secondary')));
    expect(taps, 1);
    expect(find.text('Retry'), findsNothing);
  });
}
