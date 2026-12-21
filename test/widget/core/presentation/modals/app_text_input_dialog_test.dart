// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/presentation/modals/app_text_input_dialog.dart';
import 'package:saddle/core/presentation/modals/modal_service.dart';

import '../../../helpers/test_app.dart';

void main() {
  setUpAll(loadTestTranslations);

  late BuildContext host;

  Future<void> pumpHost(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Builder(
          builder: (context) {
            host = context;
            return const SizedBox();
          },
        ),
      ),
    ),
  );

  Future<String?> open() => ModalService.showPopup<String>(
    context: host,
    builder: (_) => const AppTextInputDialog(
      title: 'Rename',
      label: 'Scooter name',
      fieldId: 'name',
      initialText: 'Bolt',
      maxLength: 10,
    ),
  );

  Finder field() => find.byKey(const Key('name'));

  testWidgets('starts with the initial text and a label', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Scooter name'), findsOneWidget);
    expect(tester.widget<TextField>(field()).controller?.text, 'Bolt');
    expect(tester.widget<TextField>(field()).maxLength, 10);
    await tester.tap(find.byKey(const Key('name_save')));
    await tester.pumpAndSettle();
    expect(await result, 'Bolt');
  });

  testWidgets('save returns the trimmed text', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    await tester.enterText(field(), '  Zippy ');
    await tester.tap(find.byKey(const Key('name_save')));
    await tester.pumpAndSettle();
    expect(await result, 'Zippy');
  });

  testWidgets('the keyboard done action saves too', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    await tester.enterText(field(), 'Comet');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(await result, 'Comet');
  });

  testWidgets('cancel returns nothing', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    await tester.enterText(field(), 'Comet');
    await tester.tap(find.byKey(const Key('name_cancel')));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('the field and actions carry semantics ids', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    for (final id in ['name', 'name_save', 'name_cancel']) {
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.identifier == id,
        ),
        findsOneWidget,
      );
    }
    await tester.tap(find.byKey(const Key('name_cancel')));
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });
}
