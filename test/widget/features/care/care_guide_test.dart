import 'package:auto_route/auto_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/presentation/design/design.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/care/domain/entities/bike_reading.dart';
import 'package:saddle/features/care/domain/entities/care_record.dart';
import 'package:saddle/features/care/domain/entities/care_settings.dart';
import 'package:saddle/features/care/domain/entities/care_snapshot.dart';
import 'package:saddle/features/care/domain/enums/care_item.dart';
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
import 'package:saddle/features/care/presentation/views/widgets/care_guide_section.dart';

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
  final complete = VehicleProfile(
    purchaseDate: DateTime(2026, 10, 20),
    purchaseOdometerKm: 10,
    serviceIntervalKm: 3000,
    serviceIntervalMonths: 6,
    insuranceExpiry: DateTime(2027, 10, 19),
  );
  CareSnapshot snapshot({
    VehicleProfile? profile,
    BikeReading? reading = const BikeReading(t: 0, odometerTenths: 5000),
  }) => CareSnapshot(
    records: [
      CareRecord(item: CareItem.insurance, due: complete.insuranceExpiry),
      CareRecord.initial(item: CareItem.puc),
    ],
    reading: reading,
    profile: profile ?? complete,
    model: VehicleModel.ntorqU812,
  );

  late MockWatchCare watchCare;
  late MockRecordService recordService;
  late CareBloc bloc;
  late MockGetSettings getSettings;

  setUpAll(() async {
    loadTestTranslations();
    await initializeDateFormatting();
    registerFallbackValue(
      RecordServiceParams(odometerTenths: 0, date: DateTime(2026)),
    );
  });

  setUp(() {
    watchCare = MockWatchCare();
    recordService = MockRecordService();
    getSettings = MockGetSettings();
    when(() => watchCare()).thenAnswer((_) => Stream.value(snapshot()));
    when(
      () => getSettings(),
    ).thenAnswer((_) async => const Right(CareSettings()));
    when(
      () => recordService(params: any(named: 'params')),
    ).thenAnswer((_) async => const Right(null));
  });

  void buildBloc() {
    bloc = CareBloc(
      watchCare: watchCare,
      getSettings: getSettings,
      saveSettings: MockSaveSettings(),
      addFill: MockAddFill(),
      updateFill: MockUpdateFill(),
      deleteFill: MockDeleteFill(),
      saveRecord: MockSaveRecord(),
      recordService: recordService,
      now: now,
    );
    addTearDown(bloc.close);
  }

  Future<void> pump(
    WidgetTester tester, {
    Size size = const Size(1280, 2400),
    Widget Function(Widget screen)? wrap,
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    buildBloc();
    final screen = BlocProvider.value(
      value: bloc..add(const CareStarted()),
      child: const CareScreen(),
    );
    await tester.pumpWidget(
      wrap?.call(screen) ?? MaterialApp(theme: AppTheme.light, home: screen),
    );
    await tester.pumpAndSettle();
  }

  void useSnapshot(CareSnapshot value) =>
      when(() => watchCare()).thenAnswer((_) => Stream.value(value));

  testWidgets('shows the next service with its countdown and papers', (
    tester,
  ) async {
    await pump(tester);
    expect(find.byKey(const Key('care_guide')), findsOneWidget);
    expect(find.text('Service guide'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('care_guide_hero')),
        matching: find.text('Free service 1'),
      ),
      findsOneWidget,
    );
    expect(find.text('Due soon'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
    expect(find.text('days left'), findsOneWidget);
    expect(find.text('At 1,010 km · By Nov 20, 2026'), findsOneWidget);
    expect(
      find.text('Every 3000 km or 6 months, whichever comes first'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('care_guide_prompt')), findsNothing);
    expect(find.byType(SaddleProgressRing), findsWidgets);
    expect(
      find.text("Typical schedule for your model. Follow your owner's manual."),
      findsOneWidget,
    );
  });

  testWidgets('shows the papers from the profile expiry', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('care_guide_documents')), findsOneWidget);
    expect(find.byKey(const Key('care_guide_doc_insurance')), findsOneWidget);
    expect(find.byKey(const Key('care_guide_doc_puc')), findsOneWidget);
    expect(find.text('Expires in 347 days'), findsWidgets);
    expect(find.text('Set the expiry date'), findsWidgets);
  });

  testWidgets('prompts for garage details but still shows a schedule', (
    tester,
  ) async {
    useSnapshot(snapshot(profile: const VehicleProfile()));
    await pump(tester);
    expect(find.byKey(const Key('care_guide_prompt')), findsOneWidget);
    expect(
      find.text(
        'Add purchase date & service details in Garage for an accurate '
        'schedule',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('care_guide_hero')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('care_guide_hero')),
        matching: find.text('Free service 1'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('the prompt opens vehicle settings', (tester) async {
    useSnapshot(snapshot(profile: const VehicleProfile()));
    buildBloc();
    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: 'Care',
          path: '/',
          initial: true,
          builder: (_, _) => BlocProvider.value(
            value: bloc..add(const CareStarted()),
            child: const CareScreen(),
          ),
        ),
        NamedRouteDef(
          name: VehicleSettingsRoute.name,
          path: '/settings',
          builder: (_, _) => const SizedBox(key: Key('settings')),
        ),
      ],
    );
    tester.view
      ..physicalSize = const Size(1280, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_guide_prompt_action')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings')), findsOneWidget);
  });

  testWidgets('the schedule sheet lists every service with its work', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('care_guide_schedule')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care_guide_sheet')), findsOneWidget);
    expect(find.text('Service schedule'), findsOneWidget);
    for (var index = 0; index < 6; index++) {
      expect(
        find.byKey(Key('care_guide_entry_$index'), skipOffstage: false),
        findsOneWidget,
      );
    }
    expect(find.text('Next'), findsOneWidget);
    expect(
      find.byKey(const Key('care_guide_entry_0_engineOilChange')),
      findsOneWidget,
    );
    expect(find.text('Change engine oil'), findsOneWidget);
    expect(
      find.byKey(const Key('care_guide_entry_1_engineOilChange')),
      findsNothing,
    );

    await tester.ensureVisible(find.byKey(const Key('care_guide_entry_1')));
    await tester.tap(find.byKey(const Key('care_guide_entry_1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('care_guide_entry_1_cvtInspection')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('care_guide_entry_1')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('care_guide_entry_1_cvtInspection')),
      findsNothing,
    );
  });

  testWidgets('done services show a tick and what was recorded', (
    tester,
  ) async {
    useSnapshot(
      snapshot(
        profile: complete.copyWith(
          lastServiceOdometerKm: 1100,
          lastServiceDate: DateTime(2026, 10, 30),
        ),
      ),
    );
    await pump(tester);
    expect(
      find.descendant(
        of: find.byKey(const Key('care_guide_hero')),
        matching: find.text('Free service 2'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('care_guide_schedule')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    expect(find.text('Done at 1,100 km · Done Oct 30, 2026'), findsOneWidget);
  });

  testWidgets('marking the service done confirms, records and thanks', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('care_guide_mark_done')));
    await tester.pumpAndSettle();
    expect(find.text('Mark service as done?'), findsOneWidget);
    expect(
      find.text(
        'Record Free service 1 as done at 500 km today. Matching care items '
        'such as engine oil restart from here.',
      ),
      findsOneWidget,
    );
    verifyNever(() => recordService(params: any(named: 'params')));

    await tester.tap(find.byKey(const Key('care_guide_mark_done_confirm')));
    await tester.pumpAndSettle();
    verify(
      () => recordService(
        params: RecordServiceParams(
          odometerTenths: 5000,
          date: now(),
          items: const [CareItem.engineOil],
        ),
      ),
    ).called(1);
    expect(find.text('Service recorded'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('cancelling the confirmation records nothing', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('care_guide_mark_done')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('care_guide_mark_done_confirm_cancel')),
    );
    await tester.pumpAndSettle();
    verifyNever(() => recordService(params: any(named: 'params')));
    expect(find.text('Service recorded'), findsNothing);
  });

  testWidgets('the sheet can mark the next service done too', (tester) async {
    await pump(tester);
    await tester.tap(find.byKey(const Key('care_guide_schedule')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_guide_sheet_mark_done')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const Key('care_guide_sheet_mark_done_confirm')),
    );
    await tester.pumpAndSettle();
    verify(() => recordService(params: any(named: 'params'))).called(1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('a failed record shows the error toast only', (tester) async {
    when(
      () => recordService(params: any(named: 'params')),
    ).thenAnswer((_) async => const Left(Failure.unknown()));
    await pump(tester);
    await tester.tap(find.byKey(const Key('care_guide_mark_done')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('care_guide_mark_done_confirm')));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    expect(find.text('Service recorded'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });

  testWidgets('marking done is disabled without an odometer', (tester) async {
    useSnapshot(snapshot(reading: null));
    await pump(tester);
    final button = tester.widget<SaddleButton>(
      find.byKey(const Key('care_guide_mark_done')),
    );
    expect(button.onPressed, isNull);
    expect(
      find.text('Connect the scooter once to mark a service done.'),
      findsOneWidget,
    );
  });

  testWidgets('the guide fits a compact screen with large text', (
    tester,
  ) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view
      ..physicalSize = const Size(360, 4000)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    buildBloc();
    final state = CareState(
      snapshot: snapshot(profile: const VehicleProfile()),
      now: now,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider.value(
          value: bloc,
          child: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(SaddleSpacing.screenGutter),
              child: CareGuideSection(state: state),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.byKey(const Key('care_guide_schedule')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('care_guide_sheet')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('exposes semantics identifiers for the guide', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);
    expect(find.bySemanticsIdentifier('care_guide_hero'), findsOneWidget);
    expect(find.bySemanticsIdentifier('care_guide_mark_done'), findsOneWidget);
    expect(find.bySemanticsIdentifier('care_guide_schedule'), findsOneWidget);
    handle.dispose();
  });
}
