// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/presentation/modals/app_confirm_dialog.dart';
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

  Future<bool?> open({bool destructive = false}) =>
      ModalService.showPopup<bool>(
        context: host,
        builder: (_) => AppConfirmDialog(
          title: 'Remove',
          message: 'Remove Bolt?',
          confirmLabel: 'Remove it',
          confirmId: 'confirm',
          destructive: destructive,
        ),
      );

  testWidgets('confirm resolves true', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    expect(find.text('Remove'), findsOneWidget);
    expect(find.text('Remove Bolt?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm')));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
  });

  testWidgets('cancel resolves false', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirm_cancel')));
    await tester.pumpAndSettle();
    expect(await result, isFalse);
  });

  testWidgets('dismissing resolves null', (tester) async {
    await pumpHost(tester);
    final result = open();
    await tester.pumpAndSettle();
    await tester.tapAt(Offset.zero);
    await tester.pumpAndSettle();
    expect(await result, isNull);
  });

  testWidgets('a destructive confirm uses the error colours', (tester) async {
    await pumpHost(tester);
    final scheme = AppTheme.light.colorScheme;
    unawaited(open(destructive: true));
    await tester.pumpAndSettle();
    final style = tester
        .widget<FilledButton>(find.byKey(const Key('confirm')))
        .style;
    expect(style?.backgroundColor?.resolve({}), scheme.error);
    expect(style?.foregroundColor?.resolve({}), scheme.onError);
  });

  testWidgets('a plain confirm keeps the theme style', (tester) async {
    await pumpHost(tester);
    unawaited(open());
    await tester.pumpAndSettle();
    expect(
      tester.widget<FilledButton>(find.byKey(const Key('confirm'))).style,
      isNull,
    );
  });

  testWidgets('both actions carry semantics ids', (tester) async {
    await pumpHost(tester);
    unawaited(open());
    await tester.pumpAndSettle();
    for (final id in ['confirm', 'confirm_cancel']) {
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.identifier == id,
        ),
        findsOneWidget,
      );
    }
  });
}
