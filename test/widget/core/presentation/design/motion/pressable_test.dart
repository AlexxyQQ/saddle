import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/motion/motion.dart';

Widget _host(Widget child) => MaterialApp(
  home: Scaffold(body: Center(child: child)),
);

double _scale(WidgetTester tester) => tester
    .widget<Transform>(
      find.descendant(
        of: find.byType(Pressable),
        matching: find.byType(Transform),
      ),
    )
    .transform
    .entry(0, 0);

void main() {
  const box = SizedBox(width: 100, height: 60, key: Key('box'));

  testWidgets('fires onTap on pointer up inside and scales on down', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(_host(Pressable(onTap: () => taps++, child: box)));
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('box'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_scale(tester), lessThan(0.99));
    expect(taps, 0);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
    expect(_scale(tester), closeTo(1, 0.001));
  });

  testWidgets('cancels when dragged out and re-engages on return', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(_host(Pressable(onTap: () => taps++, child: box)));
    final center = tester.getCenter(find.byKey(const Key('box')));
    final out = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 50));
    await out.moveBy(const Offset(0, 120));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_scale(tester), closeTo(1, 0.01));
    await out.up();
    await tester.pumpAndSettle();
    expect(taps, 0);

    final back = await tester.startGesture(center);
    await tester.pump(const Duration(milliseconds: 50));
    await back.moveBy(const Offset(0, 120));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await back.moveBy(const Offset(0, -120));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(_scale(tester), lessThan(0.99));
    await back.up();
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  testWidgets('exposes button semantics with tap action', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(Pressable(onTap: () {}, semanticLabel: 'Go', child: box)),
    );
    final node = tester.getSemantics(find.byType(Pressable));
    expect(node.label, 'Go');
    expect(node.flagsCollection.isButton, isTrue);
    expect(node.flagsCollection.isEnabled, Tristate.isTrue);
    expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    handle.dispose();
  });

  testWidgets('activates with Enter when focused', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_host(Pressable(onTap: () => taps++, child: box)));
    Focus.of(tester.element(find.byKey(const Key('box')))).requestFocus();
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('long press fires onLongPress and not onTap', (tester) async {
    var taps = 0;
    var longs = 0;
    await tester.pumpWidget(
      _host(
        Pressable(onTap: () => taps++, onLongPress: () => longs++, child: box),
      ),
    );
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('box'))),
    );
    await tester.pump(const Duration(seconds: 1));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(longs, 1);
    expect(taps, 0);
  });
}
