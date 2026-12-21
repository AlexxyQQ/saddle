import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/design.dart';

const _dests = [
  SaddleNavDestination(
    id: 'tab_home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home,
    label: 'Home',
  ),
  SaddleNavDestination(
    id: 'tab_ride',
    icon: Icons.route_outlined,
    selectedIcon: Icons.route,
    label: 'Ride',
  ),
  SaddleNavDestination(
    id: 'tab_care',
    icon: Icons.build_outlined,
    selectedIcon: Icons.build,
    label: 'Care',
  ),
];

class _Host extends StatefulWidget {
  const _Host({this.rail = false});

  final bool rail;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int index = 0;

  @override
  Widget build(BuildContext context) => widget.rail
      ? Row(
          children: [
            SaddleNavRail(
              destinations: _dests,
              selectedIndex: index,
              onSelected: (i) => setState(() => index = i),
            ),
          ],
        )
      : Align(
          alignment: Alignment.bottomCenter,
          child: SaddleNavBar(
            destinations: _dests,
            selectedIndex: index,
            onSelected: (i) => setState(() => index = i),
          ),
        );
}

Widget _app({bool rail = false}) => MaterialApp(
  theme: SaddleThemeData.build(brightness: Brightness.dark),
  home: Scaffold(body: _Host(rail: rail)),
);

Finder _semantics(String id) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.identifier == id,
);

void main() {
  setUp(() => Haptics.enabled.value = false);

  testWidgets('every destination has a key and semantics id', (tester) async {
    await tester.pumpWidget(_app());
    for (final d in _dests) {
      expect(find.byKey(Key(d.id)), findsOneWidget);
      expect(_semantics(d.id), findsOneWidget);
    }
  });

  testWidgets('tap selects and updates selected semantics', (tester) async {
    await tester.pumpWidget(_app());
    bool selected(String id) =>
        tester.widget<Semantics>(_semantics(id)).properties.selected ?? false;
    expect(selected('tab_home'), isTrue);
    expect(selected('tab_ride'), isFalse);

    await tester.tap(find.byKey(const Key('tab_ride')));
    await tester.pumpAndSettle();
    expect(selected('tab_ride'), isTrue);
    expect(selected('tab_home'), isFalse);
  });

  testWidgets('targets are at least 48dp', (tester) async {
    await tester.pumpWidget(_app());
    for (final d in _dests) {
      final size = tester.getSize(find.byKey(Key(d.id)));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    }
  });

  testWidgets('rail selects with the same behaviour', (tester) async {
    await tester.pumpWidget(_app(rail: true));
    await tester.tap(find.byKey(const Key('tab_care')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<Semantics>(_semantics('tab_care')).properties.selected,
      isTrue,
    );
  });
}
