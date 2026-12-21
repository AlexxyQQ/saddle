import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/motion/motion.dart';

Widget _host({required int tick, Duration delay = Duration.zero}) =>
    Directionality(
      textDirection: TextDirection.ltr,
      child: Entrance(delay: delay, child: Text('tick $tick')),
    );

double _opacity(WidgetTester tester) => tester
    .widgetList<Opacity>(find.byType(Opacity))
    .fold<double>(1, (acc, o) => acc * o.opacity);

void main() {
  testWidgets('fades in once and settles', (tester) async {
    await tester.pumpWidget(_host(tick: 0));
    expect(_opacity(tester), lessThan(0.5));
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
    expect(find.text('tick 0'), findsOneWidget);
  });

  testWidgets('does not replay on rebuild', (tester) async {
    await tester.pumpWidget(_host(tick: 0));
    await tester.pumpAndSettle();
    await tester.pumpWidget(_host(tick: 1));
    expect(_opacity(tester), 1);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('respects delay', (tester) async {
    await tester.pumpWidget(
      _host(tick: 0, delay: const Duration(milliseconds: 200)),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(_opacity(tester), 0);
    await tester.pumpAndSettle();
    expect(_opacity(tester), 1);
  });

  test('stagger is non-uniform and capped', () {
    final d = EntranceStagger.delays(count: 12);
    expect(d.first, Duration.zero);
    expect(d.last, lessThanOrEqualTo(EntranceStagger.maxTotal));
    final steps = [for (var i = 1; i < d.length; i++) d[i] - d[i - 1]];
    expect(steps[0], greaterThan(steps[3]));
  });
}
