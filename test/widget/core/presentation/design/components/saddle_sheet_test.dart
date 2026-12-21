// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/design.dart';

Widget _app(void Function(BuildContext) onReady) => MaterialApp(
  theme: SaddleThemeData.build(brightness: Brightness.dark),
  home: Scaffold(
    body: Builder(
      builder: (context) {
        onReady(context);
        return const SizedBox.expand();
      },
    ),
  ),
);

void main() {
  late BuildContext host;
  const body = Key('sheet_body');

  setUp(() => Haptics.enabled.value = false);

  Future<void> open(WidgetTester tester, {bool dismissible = true}) async {
    await tester.pumpWidget(_app((c) => host = c));
    unawaited(
      showSaddleSheet<String>(
        context: host,
        isDismissible: dismissible,
        builder: (_) => const SizedBox(
          key: body,
          height: 200,
          child: Center(child: Text('hello')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('opens', (tester) async {
    await open(tester);
    expect(find.text('hello'), findsOneWidget);
    expect(find.byKey(const Key('saddle_sheet_handle')), findsOneWidget);
  });

  testWidgets('a fling down dismisses', (tester) async {
    await open(tester);
    await tester.fling(find.byKey(body), const Offset(0, 200), 2500);
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsNothing);
  });

  testWidgets('dragging far enough dismisses', (tester) async {
    await open(tester);
    await tester.drag(find.byKey(body), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsNothing);
  });

  testWidgets('a small drag springs back', (tester) async {
    await open(tester);
    final before = tester.getTopLeft(find.byKey(body)).dy;
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(body)),
    );
    await gesture.moveBy(const Offset(0, 30));
    await tester.pump();
    expect(tester.getTopLeft(find.byKey(body)).dy, greaterThan(before + 20));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    expect(tester.getTopLeft(find.byKey(body)).dy, closeTo(before, 0.5));
  });

  testWidgets('barrier tap dismisses with null', (tester) async {
    await tester.pumpWidget(_app((c) => host = c));
    String? result = 'unset';
    unawaited(
      showSaddleSheet<String>(
        context: host,
        builder: (_) => const SizedBox(height: 200, child: Text('hello')),
      ).then((v) => result = v),
    );
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsNothing);
    expect(result, isNull);
  });

  testWidgets('non dismissible sheet ignores barrier and drags', (
    tester,
  ) async {
    await open(tester, dismissible: false);
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
    await tester.drag(find.byKey(body), const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(find.text('hello'), findsOneWidget);
  });

  testWidgets('Navigator.pop returns a result', (tester) async {
    await tester.pumpWidget(_app((c) => host = c));
    String? result;
    unawaited(
      showSaddleSheet<String>(
        context: host,
        builder: (context) => TextButton(
          onPressed: () => Navigator.of(context).pop('done'),
          child: const Text('go'),
        ),
      ).then((v) => result = v),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(result, 'done');
    expect(find.text('go'), findsNothing);
  });
}
