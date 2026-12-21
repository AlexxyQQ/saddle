import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/presentation/modals/app_bottom_sheet.dart';
import 'package:saddle/core/presentation/modals/app_popup_dialog.dart';
import 'package:saddle/core/presentation/modals/modal_service.dart';

void main() {
  const sheetTitle = 'Pick';
  const sheetBody = 'sheet body';
  const sheetAction = 'Done';
  const lockedSheetBody = 'locked';
  const popupTitle = 'Sure?';
  const popupBody = 'popup body';
  const popupAction = 'Yes';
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

  Future<String?> openSheet() => ModalService.showSheet<String>(
    context: host,
    builder: (context) => AppBottomSheet(
      title: sheetTitle,
      actions: [
        TextButton(
          key: const Key('done'),
          onPressed: () => Navigator.of(context).pop('done'),
          child: const Text(sheetAction),
        ),
      ],
      child: const Text(sheetBody),
    ),
  );

  Future<String?> openPopup({bool barrierDismissible = true}) =>
      ModalService.showPopup<String>(
        context: host,
        barrierDismissible: barrierDismissible,
        builder: (context) => AppPopupDialog(
          title: popupTitle,
          content: const Text(popupBody),
          actions: [
            TextButton(
              key: const Key('yes'),
              onPressed: () => Navigator.of(context).pop('yes'),
              child: const Text(popupAction),
            ),
          ],
        ),
      );

  testWidgets('sheet returns a typed result', (tester) async {
    await pumpHost(tester);
    final result = openSheet();
    await tester.pumpAndSettle();

    expect(find.text(sheetTitle), findsOneWidget);
    expect(find.text(sheetBody), findsOneWidget);
    expect(find.byKey(const Key('saddle_sheet_handle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('done')));
    await tester.pumpAndSettle();

    expect(await result, 'done');
    expect(find.text(sheetBody), findsNothing);
  });

  testWidgets('sheet dismissed by tapping the barrier completes with null', (
    tester,
  ) async {
    await pumpHost(tester);
    final result = openSheet();
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(await result, isNull);
    expect(find.text(sheetBody), findsNothing);
  });

  testWidgets('non-dismissible sheet ignores barrier taps', (tester) async {
    await pumpHost(tester);
    unawaited(
      ModalService.showSheet<String>(
        context: host,
        isDismissible: false,
        builder: (_) => const AppBottomSheet(child: Text(lockedSheetBody)),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    expect(find.text(lockedSheetBody), findsOneWidget);
    expect(find.byKey(const Key('saddle_sheet_handle')), findsNothing);
  });

  testWidgets('popup returns a typed result', (tester) async {
    await pumpHost(tester);
    final result = openPopup();
    await tester.pumpAndSettle();

    expect(find.byType(AppPopupDialog), findsOneWidget);
    expect(find.text(popupBody), findsOneWidget);

    await tester.tap(find.byKey(const Key('yes')));
    await tester.pumpAndSettle();

    expect(await result, 'yes');
    expect(find.byType(AppPopupDialog), findsNothing);
  });

  testWidgets('popup dismissed by tapping the barrier completes with null', (
    tester,
  ) async {
    await pumpHost(tester);
    final result = openPopup();
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(await result, isNull);
  });

  testWidgets('non-dismissible popup ignores barrier taps', (tester) async {
    await pumpHost(tester);
    unawaited(openPopup(barrierDismissible: false));
    await tester.pumpAndSettle();

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(AppPopupDialog), findsOneWidget);
  });
}
