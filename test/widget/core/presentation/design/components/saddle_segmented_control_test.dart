// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/components/saddle_segmented_control.dart';
import 'package:saddle/core/presentation/design/theme/saddle_theme_data.dart';

enum _P { a, b, c }

class _Host extends StatefulWidget {
  const _Host();
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  _P selected = _P.a;
  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: SaddleThemeData.build(brightness: Brightness.dark),
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 300,
          child: SaddleSegmentedControl<_P>(
            keyPrefix: 'seg',
            selected: selected,
            onChanged: (v) => setState(() => selected = v),
            segments: [
              for (final p in _P.values) SaddleSegment(value: p, label: p.name),
            ],
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('tap selects segment', (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.tap(find.byKey(const Key('seg_c')));
    await tester.pumpAndSettle();
    final state = tester.state<State<_Host>>(find.byType(_Host)) as _HostState;
    expect(state.selected, _P.c);
  });

  testWidgets('drag and release snaps to nearest segment', (tester) async {
    await tester.pumpWidget(const _Host());
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('seg_a'))),
    );
    await gesture.moveBy(const Offset(30, 0));
    await tester.pump();
    await gesture.moveBy(const Offset(100, 0));
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
    final state = tester.state<State<_Host>>(find.byType(_Host)) as _HostState;
    expect(state.selected, _P.b);
  });

  testWidgets('segments expose selected button semantics', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const _Host());
    expect(
      tester.getSemantics(find.byKey(const Key('seg_a'))),
      isSemantics(label: 'a', isButton: true, isSelected: true),
    );
    expect(
      tester.getSemantics(find.byKey(const Key('seg_b'))),
      isSemantics(label: 'b', isButton: true, isSelected: false),
    );
    handle.dispose();
  });
}
