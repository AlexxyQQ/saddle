// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/components/saddle_switch.dart';
import 'package:saddle/core/presentation/design/theme/saddle_theme_data.dart';

class _Host extends StatefulWidget {
  const _Host();
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool on = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
    theme: SaddleThemeData.build(brightness: Brightness.dark),
    home: Scaffold(
      body: Center(
        child: SaddleSwitch(
          value: on,
          semanticLabel: 'Alerts',
          onChanged: (v) => setState(() => on = v),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('tap toggles', (tester) async {
    await tester.pumpWidget(const _Host());
    await tester.tap(find.byType(SaddleSwitch));
    await tester.pumpAndSettle();
    expect((tester.state(find.byType(_Host)) as _HostState).on, isTrue);
    await tester.tap(find.byType(SaddleSwitch));
    await tester.pumpAndSettle();
    expect((tester.state(find.byType(_Host)) as _HostState).on, isFalse);
  });

  testWidgets('semantics reflect toggled state', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(const _Host());
    expect(
      tester.getSemantics(find.byType(SaddleSwitch)),
      isSemantics(label: 'Alerts', hasToggledState: true, isToggled: false),
    );
    await tester.tap(find.byType(SaddleSwitch));
    await tester.pumpAndSettle();
    expect(
      tester.getSemantics(find.byType(SaddleSwitch)),
      isSemantics(hasToggledState: true, isToggled: true),
    );
    handle.dispose();
  });
}
