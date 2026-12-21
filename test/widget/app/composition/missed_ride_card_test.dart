// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/composition/missed_ride_card.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/analytics/domain/entities/missed_ride.dart';
import 'package:saddle/features/analytics/domain/usecases/dismiss_missed_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/mark_missed_ride_prompted_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/record_missed_ride_use_case.dart';
import 'package:saddle/features/analytics/domain/usecases/watch_missed_rides_use_case.dart';
import 'package:saddle/features/analytics/presentation/bloc/missed_ride_bloc.dart';

import '../../helpers/test_app.dart';

class _Watch extends Mock implements WatchMissedRidesUseCase {}

class _Mark extends Mock implements MarkMissedRidePromptedUseCase {}

class _Record extends Mock implements RecordMissedRideUseCase {}

class _Dismiss extends Mock implements DismissMissedRideUseCase {}

void main() {
  setUpAll(loadTestTranslations);

  final older = MissedRide(
    id: 1,
    bike: 'A',
    fromOdometerTenths: 10000,
    toOdometerTenths: 10050,
    fromT: DateTime(2026, 12, 17, 8, 5).millisecondsSinceEpoch,
    toT: DateTime(2026, 12, 18).millisecondsSinceEpoch,
  );
  final newer = MissedRide(
    id: 2,
    bike: 'A',
    fromOdometerTenths: 10050,
    toOdometerTenths: 10174,
    fromT: DateTime(2026, 12, 18, 18, 40).millisecondsSinceEpoch,
    toT: DateTime(2026, 12, 19).millisecondsSinceEpoch,
  );
  final dialog = find.byKey(const Key('missed_ride_dialog'));
  final card = find.byKey(const Key('dashboard_missed_ride'));

  late StreamController<List<MissedRide>> rides;
  late _Watch watch;
  late _Mark mark;
  late _Record record;
  late _Dismiss dismiss;
  MissedRideBloc? started;

  MissedRideBloc startBloc() => started ??= MissedRideBloc(
    watch: watch,
    markPrompted: mark,
    record: record,
    dismiss: dismiss,
  )..add(const MissedRideStarted());

  setUp(() {
    rides = StreamController<List<MissedRide>>.broadcast();
    watch = _Watch();
    mark = _Mark();
    record = _Record();
    dismiss = _Dismiss();
    when(watch.call).thenAnswer((_) => rides.stream);
    when(
      () => mark(id: any(named: 'id')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => record(id: any(named: 'id')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => dismiss(id: any(named: 'id')),
    ).thenAnswer((_) async => const Right(null));
    started = null;
  });
  tearDown(() {
    unawaited(started?.close());
    unawaited(rides.close());
  });

  Widget app({Widget? body, ThemeData? theme, double textScale = 1}) =>
      MaterialApp(
        theme: theme ?? AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: BlocProvider<MissedRideBloc>.value(
          value: startBloc(),
          child:
              body ??
              const Scaffold(
                body: SingleChildScrollView(child: MissedRideCard()),
              ),
        ),
      );

  Future<void> emit(WidgetTester tester, List<MissedRide> pending) async {
    rides.add(pending);
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('shows nothing without a pending gap', (tester) async {
    await tester.pumpWidget(app());
    await emit(tester, const []);

    expect(card, findsNothing);
    expect(dialog, findsNothing);
  });

  testWidgets('asks once and keeps a card after not now', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(app());

    await emit(tester, [newer, older]);

    expect(dialog, findsOneWidget);
    expect(
      find.textContaining(
        'Your scooter covered 12.4 km without Saddle connected since',
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsIdentifier('missed_ride_dialog_save'),
      findsOneWidget,
    );

    await tap(tester, 'missed_ride_dialog_later');
    await emit(tester, [newer.copyWith(prompted: true), older]);

    expect(dialog, findsNothing);
    expect(card, findsOneWidget);
    expect(find.textContaining('12.4 km without Saddle'), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('dashboard_missed_ride_save'),
      findsOneWidget,
    );
    verify(() => mark(id: 2)).called(1);
    verifyNever(() => record(id: any(named: 'id')));
    verifyNever(() => dismiss(id: any(named: 'id')));
    handle.dispose();
  });

  testWidgets('tapping outside the dialog means not now', (tester) async {
    await tester.pumpWidget(app());
    await emit(tester, [newer]);

    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(dialog, findsNothing);
    expect(card, findsOneWidget);
    verifyNever(() => dismiss(id: any(named: 'id')));
  });

  testWidgets('saving moves on to the next gap one at a time', (tester) async {
    await tester.pumpWidget(app());
    await emit(tester, [newer, older]);

    await tap(tester, 'missed_ride_dialog_save');
    await emit(tester, [older]);

    verify(() => record(id: 2)).called(1);
    expect(dialog, findsOneWidget);
    expect(find.textContaining('covered 5.0 km'), findsOneWidget);
  });

  testWidgets('do not save dismisses the gap', (tester) async {
    await tester.pumpWidget(app());
    await emit(tester, [newer]);

    await tap(tester, 'missed_ride_dialog_discard');
    await emit(tester, const []);

    verify(() => dismiss(id: 2)).called(1);
    expect(card, findsNothing);
  });

  testWidgets('the card saves and discards', (tester) async {
    await tester.pumpWidget(app());
    await emit(tester, [newer.copyWith(prompted: true)]);

    await tap(tester, 'dashboard_missed_ride_save');
    await tap(tester, 'dashboard_missed_ride_discard');

    expect(dialog, findsNothing);
    verify(() => record(id: 2)).called(1);
    verify(() => dismiss(id: 2)).called(1);
  });

  testWidgets('a failed save is shown and can be retried', (tester) async {
    when(
      () => record(id: 2),
    ).thenAnswer((_) async => const Left(Failure.unknown()));
    await tester.pumpWidget(app());
    await emit(tester, [newer]);

    await tap(tester, 'missed_ride_dialog_save');

    expect(
      find.byKey(const Key('dashboard_missed_ride_error')),
      findsOneWidget,
    );
    await tap(tester, 'dashboard_missed_ride_save');
    verify(() => record(id: 2)).called(2);
  });

  testWidgets('a failed load offers a retry', (tester) async {
    await tester.pumpWidget(app());
    rides.addError(const Failure.unknown());
    await tester.pumpAndSettle();

    await tap(tester, 'dashboard_missed_ride_retry');

    verify(watch.call).called(2);
  });

  testWidgets('waits until another route is closed', (tester) async {
    await tester.pumpWidget(app());
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    unawaited(
      navigator.push(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
    );
    await tester.pumpAndSettle();

    await emit(tester, [newer]);
    expect(dialog, findsNothing);

    navigator.pop();
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
  });

  testWidgets('waits until another dialog is closed', (tester) async {
    await tester.pumpWidget(app());
    final context = tester.element(find.byType(MissedRideCard));
    unawaited(
      showDialog<void>(
        context: context,
        builder: (_) => const AlertDialog(title: Text('Other')),
      ),
    );
    await tester.pumpAndSettle();

    await emit(tester, [newer]);
    expect(dialog, findsNothing);

    Navigator.of(context, rootNavigator: true).pop();
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
  });

  testWidgets('waits while its tab is hidden', (tester) async {
    final tab = ValueNotifier(1);
    addTearDown(tab.dispose);
    await tester.pumpWidget(
      app(
        body: Scaffold(
          body: ValueListenableBuilder<int>(
            valueListenable: tab,
            builder: (context, index, _) => IndexedStack(
              index: index,
              children: const [MissedRideCard(), SizedBox()],
            ),
          ),
        ),
      ),
    );

    await emit(tester, [newer]);
    expect(dialog, findsNothing);

    tab.value = 0;
    await tester.pumpAndSettle();
    expect(dialog, findsOneWidget);
  });

  for (final theme in [AppTheme.light, AppTheme.dark]) {
    testWidgets('fits a small screen at double text in ${theme.brightness}', (
      tester,
    ) async {
      tester.view
        ..physicalSize = const Size(320, 568)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(app(theme: theme, textScale: 2));

      await emit(tester, [newer]);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(
        find.byKey(const Key('missed_ride_dialog_later')),
      );
      await tap(tester, 'missed_ride_dialog_later');
      expect(card, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
