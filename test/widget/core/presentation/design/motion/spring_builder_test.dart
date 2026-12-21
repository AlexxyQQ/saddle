import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/motion/motion.dart';

Widget _host(double value, List<double> log) => Directionality(
  textDirection: TextDirection.ltr,
  child: SpringBuilder(
    value: value,
    builder: (context, v, _) {
      log.add(v);
      return const SizedBox();
    },
  ),
);

void main() {
  testWidgets('settles at target', (tester) async {
    final log = <double>[];
    await tester.pumpWidget(_host(0, log));
    await tester.pumpWidget(_host(100, log));
    await tester.pumpAndSettle();
    expect(log.last, closeTo(100, 0.01));
  });

  testWidgets('retarget mid-flight continues without a jump', (tester) async {
    final log = <double>[];
    await tester.pumpWidget(_host(0, log));
    await tester.pumpWidget(_host(100, log));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    final mid = log.last;
    expect(mid, inExclusiveRange(1, 99));
    await tester.pumpWidget(_host(0, log));
    expect(log.last, closeTo(mid, 0.001));
    await tester.pump(const Duration(milliseconds: 16));
    expect((log.last - mid).abs(), lessThan(15));
    await tester.pumpAndSettle();
    expect(log.last, closeTo(0, 0.01));
  });

  testWidgets('jumps when animations are disabled', (tester) async {
    final log = <double>[];
    Widget host(double v) => MediaQuery(
      data: const MediaQueryData(disableAnimations: true),
      child: _host(v, log),
    );
    await tester.pumpWidget(host(0));
    await tester.pumpWidget(host(50));
    expect(log.last, 50);
  });
}
