import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/presentation/design/design.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/entities/fill.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
import 'package:saddle/features/care/domain/params/add_fill_params.dart';
import 'package:saddle/features/care/domain/params/record_service_params.dart';
import 'package:saddle/features/care/domain/usecases/add_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/delete_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/get_care_settings_use_case.dart';
import 'package:saddle/features/care/domain/usecases/record_service_use_case.dart';
import 'package:saddle/features/care/domain/usecases/save_care_record_use_case.dart';
import 'package:saddle/features/care/domain/usecases/save_care_settings_use_case.dart';
import 'package:saddle/features/care/domain/usecases/update_fill_use_case.dart';
import 'package:saddle/features/care/domain/usecases/watch_care_use_case.dart';
import 'package:saddle/features/care/presentation/bloc/care_bloc.dart';
import 'package:saddle/features/care/presentation/views/screens/care_screen.dart';

import '../../helpers/test_app.dart';

class MockWatchCare extends Mock implements WatchCareUseCase {}

class MockGetSettings extends Mock implements GetCareSettingsUseCase {}

class MockSaveSettings extends Mock implements SaveCareSettingsUseCase {}

class MockAddFill extends Mock implements AddFillUseCase {}

class MockUpdateFill extends Mock implements UpdateFillUseCase {}

class MockDeleteFill extends Mock implements DeleteFillUseCase {}

class MockSaveRecord extends Mock implements SaveCareRecordUseCase {}

class MockRecordService extends Mock implements RecordServiceUseCase {}

DateTime now() => DateTime(2026, 11, 6);

void main() {
  const pending = Fill(
    id: 3,
    t: 0,
    odometerTenths: 4000,
    full: true,
    auto: true,
  );
  const fill = Fill(
    id: 1,
    t: 0,
    odometerTenths: 1000,
    full: true,
    auto: false,
    litres: 5,
    cost: 500,
  );
  const snapshot = CareSnapshot(
    fills: [pending, fill],
    records: [
      CareRecord(
        item: CareItem.engineOil,
        everyKm: 3000,
        doneOdometerTenths: 0,
      ),
    ],
    reading: BikeReading(t: 0, odometerTenths: 29000),
  );

  late MockWatchCare watchCare;
  late MockAddFill addFill;
  late MockUpdateFill updateFill;
  late MockDeleteFill deleteFill;
  late MockSaveRecord saveRecord;
  late MockRecordService recordService;
  late MockGetSettings getSettings;
  late MockSaveSettings saveSettings;
  late List<Stream<CareSnapshot>> streams;
  late CareBloc bloc;

  setUpAll(() async {
    loadTestTranslations();
    await initializeDateFormatting();
    registerFallbackValue(const AddFillParams(odometerTenths: 0, full: true));
    registerFallbackValue(fill);
    registerFallbackValue(CareRecord.initial(item: CareItem.brakes));
    registerFallbackValue(const CareSettings());
    registerFallbackValue(
      RecordServiceParams(odometerTenths: 0, date: DateTime(2026)),
    );
  });

  setUp(() {
    watchCare = MockWatchCare();
    addFill = MockAddFill();
    updateFill = MockUpdateFill();
    deleteFill = MockDeleteFill();
    saveRecord = MockSaveRecord();
    recordService = MockRecordService();
    getSettings = MockGetSettings();
    saveSettings = MockSaveSettings();
    streams = [Stream.value(snapshot)];
    when(() => watchCare()).thenAnswer(
      (_) => streams.length > 1 ? streams.removeAt(0) : streams.first,
    );
    when(
      () => getSettings(),
    ).thenAnswer((_) async => const Right(CareSettings()));
    when(
      () => saveSettings(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => addFill(params: any(named: 'params')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => updateFill(fill: any(named: 'fill')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => deleteFill(id: any(named: 'id')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => saveRecord(record: any(named: 'record')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => recordService(params: any(named: 'params')),
    ).thenAnswer((_) async => const Right(null));
  });

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(1280, 2400),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    bloc = CareBloc(
      watchCare: watchCare,
      getSettings: getSettings,
      saveSettings: saveSettings,
      addFill: addFill,
      updateFill: updateFill,
      deleteFill: deleteFill,
      saveRecord: saveRecord,
      recordService: recordService,
      now: now,
    );
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider.value(
          value: bloc..add(const CareStarted()),
          child: const CareScreen(),
        ),
      ),
    );
  }

  testWidgets('shows a labelled progress indicator while loading', (
    tester,
  ) async {
    streams = [const Stream<CareSnapshot>.empty()];
    final semantics = tester.ensureSemantics();
    await pump(tester);
    await tester.pump();
    expect(find.byType(SaddleSkeleton), findsWidgets);
    expect(find.bySemanticsLabel('Loading care'), findsOneWidget);
    expect(
      tester.getSemantics(find.byKey(const Key('care_title'))),
      matchesSemantics(label: 'Care', isHeader: true),
    );
    semantics.dispose();
  });

  testWidgets('shows the empty fuel log and mileage hint', (tester) async {
    streams = [Stream.value(const CareSnapshot())];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care_fills_empty')), findsOneWidget);
    expect(find.text('No fuel stops logged yet.'), findsOneWidget);
    expect(
      find.text('Log two full fills to see your mileage.'),
      findsOneWidget,
    );
    expect(
      find.text('Connect the scooter once so Saddle knows the odometer.'),
      findsOneWidget,
    );
  });

  testWidgets('shows the error and retries', (tester) async {
    streams = [Stream.error(const Failure.unknown()), Stream.value(snapshot)];
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care_retry')), findsOneWidget);
    expect(find.byKey(const Key('care_content')), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care_retry')), findsNothing);
    expect(find.byKey(const Key('care_content')), findsOneWidget);
    verify(() => watchCare()).called(2);
  });

  testWidgets('lists fills, service items and the pending refuel', (
    tester,
  ) async {
    await pump(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care_fill_1')), findsOneWidget);
    expect(find.byKey(const Key('care_fill_3')), findsOneWidget);
    expect(find.text('100.0 km'), findsOneWidget);
    expect(find.text('Refuel at 400.0 km: add the litres'), findsOneWidget);
    expect(find.byKey(const Key('care_item_engineOil')), findsOneWidget);
    expect(find.text('100 km left'), findsOneWidget);
    expect(find.text('Odometer 2900.0 km'), findsOneWidget);

    await tester.tap(find.byKey(const Key('care_fill_delete_1')));
    await tester.pumpAndSettle();
    verify(() => deleteFill(id: 1)).called(1);

    await tester.tap(find.byKey(const Key('care_item_engineOil_done')));
    await tester.pumpAndSettle();
    verify(
      () => saveRecord(
        record: const CareRecord(
          item: CareItem.engineOil,
          everyKm: 3000,
          doneOdometerTenths: 29000,
        ),
      ),
    ).called(1);
  });

  testWidgets('stacks the cards on a compact screen', (tester) async {
    await pump(tester, size: const Size(360, 3000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final services = tester.getTopLeft(
      find.byKey(const Key('care_item_engineOil')),
    );
    final mileage = tester.getTopLeft(find.byKey(const Key('care_mileage')));
    expect(mileage.dy, lessThan(services.dy));
  });

  testWidgets('the add fill dialog validates and saves a fill', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_add_fill')));
    await tester.pumpAndSettle();

    expect(find.text('Add fill'), findsWidgets);
    final odometer = find.byKey(const Key('care_fill_odometer'));
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: odometer, matching: find.byType(EditableText)),
          )
          .controller
          .text,
      '2900.0',
    );

    await tester.enterText(odometer, '');
    await tester.tap(find.byKey(const Key('care_fill_save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter the odometer reading'), findsOneWidget);

    await tester.enterText(odometer, '2950,5');
    await tester.enterText(find.byKey(const Key('care_fill_litres')), '4.5');
    await tester.enterText(find.byKey(const Key('care_fill_cost')), '450');
    await tester.tap(find.byKey(const Key('care_fill_full')));
    await tester.tap(find.byKey(const Key('care_fill_save')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('care_fill_save')), findsNothing);
    verify(
      () => addFill(
        params: const AddFillParams(
          odometerTenths: 29505,
          full: false,
          litres: 4.5,
          cost: 450,
        ),
      ),
    ).called(1);
  });

  testWidgets('cancelling the add fill dialog adds nothing', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_add_fill')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_fill_cancel')));
    await tester.pumpAndSettle();
    verifyNever(() => addFill(params: any(named: 'params')));
  });

  testWidgets('tapping the pending refuel edits that fill', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_pending_refuel')));
    await tester.pumpAndSettle();
    expect(find.text('Edit fill'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('care_fill_litres')), '6');
    await tester.tap(find.byKey(const Key('care_fill_save')));
    await tester.pumpAndSettle();
    verify(() => updateFill(fill: pending.copyWith(litres: 6))).called(1);
  });

  testWidgets('tapping a service item edits its interval', (tester) async {
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_item_engineOil')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('care_item_every')), '2500');
    await tester.tap(find.byKey(const Key('care_item_done_now')));
    await tester.tap(find.byKey(const Key('care_item_save')));
    await tester.pumpAndSettle();
    verify(
      () => saveRecord(
        record: const CareRecord(
          item: CareItem.engineOil,
          everyKm: 2500,
          doneOdometerTenths: 29000,
        ),
      ),
    ).called(1);
  });

  testWidgets('a failed mutation shows a snack bar', (tester) async {
    when(
      () => deleteFill(id: any(named: 'id')),
    ).thenAnswer((_) async => const Left(Failure.unknown()));
    await pump(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_fill_delete_1')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
  });
}
