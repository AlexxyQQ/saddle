import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/core/presentation/design/design.dart';

void main() {
  late BuildContext host;

  setUp(() {
    Haptics.enabled.value = false;
    SaddleToast.reset();
  });

  Future<void> pumpHost(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: SaddleThemeData.build(brightness: Brightness.dark),
      home: Scaffold(
        body: Builder(
          builder: (context) {
            host = context;
            return const SizedBox.expand();
          },
        ),
      ),
    ),
  );

  testWidgets('shows and auto dismisses after 3s', (tester) async {
    await pumpHost(tester);
    SaddleToast.show(host, message: 'Saved', tone: SaddleTone.success);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Saved'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2000));
    expect(find.text('Saved'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1000));
    await tester.pumpAndSettle();
    expect(find.text('Saved'), findsNothing);
  });

  testWidgets('queues toasts one at a time', (tester) async {
    await pumpHost(tester);
    SaddleToast.show(host, message: 'First');
    SaddleToast.show(host, message: 'Second', tone: SaddleTone.danger);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Second'), findsNothing);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
    expect(find.text('Second'), findsNothing);
  });

  testWidgets('swipe up dismisses early', (tester) async {
    await pumpHost(tester);
    SaddleToast.show(host, message: 'Swipe me');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.fling(find.text('Swipe me'), const Offset(0, -150), 2000);
    await tester.pumpAndSettle();
    expect(find.text('Swipe me'), findsNothing);
  });
}
