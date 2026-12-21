// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/components/saddle_button.dart';
import 'package:saddle/core/presentation/design/theme/saddle_theme_data.dart';

Widget _app(Widget child) => MaterialApp(
  theme: SaddleThemeData.build(brightness: Brightness.dark),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets('tap fires onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(SaddleButton(label: 'Go', onPressed: () => taps++)),
    );
    await tester.tap(find.text('Go'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('disabled ignores taps', (tester) async {
    await tester.pumpWidget(
      _app(const SaddleButton(label: 'Go', onPressed: null)),
    );
    await tester.tap(find.text('Go'), warnIfMissed: false);
    await tester.pump();
    expect(find.text('Go'), findsOneWidget);
  });

  testWidgets('loading keeps width and ignores taps', (tester) async {
    var taps = 0;
    Widget build({required bool loading}) => _app(
      SaddleButton(label: 'Save', loading: loading, onPressed: () => taps++),
    );
    await tester.pumpWidget(build(loading: false));
    final before = tester.getSize(find.byType(SaddleButton));
    await tester.pumpWidget(build(loading: true));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.getSize(find.byType(SaddleButton)), before);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(SaddleButton));
    await tester.pump();
    expect(taps, 0);
  });
}
