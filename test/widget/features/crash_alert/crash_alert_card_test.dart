import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/crash_alert/data/models/emergency_contact_model.dart';
import 'package:saddle/features/crash_alert/data/repositories/crash_alert_repository_impl.dart';
import 'package:saddle/features/crash_alert/domain/services/crash_alert_service.dart';
import 'package:saddle/features/crash_alert/domain/usecases/add_emergency_contact_use_case.dart';
import 'package:saddle/features/crash_alert/domain/usecases/remove_emergency_contact_use_case.dart';
import 'package:saddle/features/crash_alert/domain/usecases/set_crash_alert_enabled_use_case.dart';
import 'package:saddle/features/crash_alert/domain/usecases/start_crash_test_use_case.dart';
import 'package:saddle/features/crash_alert/domain/usecases/watch_crash_alert_settings_use_case.dart';
import 'package:saddle/features/crash_alert/presentation/bloc/crash_alert_cubit.dart';
import 'package:saddle/features/crash_alert/presentation/views/widgets/crash_alert_card.dart';

import '../../../unit/features/crash_alert/helpers/crash_fakes.dart';
import '../../helpers/test_app.dart';

class _Service extends Mock implements ICrashAlertService {}

void main() {
  late FakeCrashLocal local;
  late _Service service;
  var ids = 0;

  setUpAll(loadTestTranslations);

  setUp(() {
    ids = 0;
    local = FakeCrashLocal();
    service = _Service();
    when(service.startTest).thenAnswer((_) async {});
  });

  Future<void> pump(
    WidgetTester tester, {
    TargetPlatform platform = TargetPlatform.android,
    double textScale = 1,
  }) async {
    final repository = CrashAlertRepositoryImpl(
      local: local,
      idSeed: () => ++ids,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(platform: platform),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider(
              create: (_) => CrashAlertCubit(
                watchSettings: WatchCrashAlertSettingsUseCase(
                  repository: repository,
                ),
                setEnabled: SetCrashAlertEnabledUseCase(repository: repository),
                addContact: AddEmergencyContactUseCase(repository: repository),
                removeContact: RemoveEmergencyContactUseCase(
                  repository: repository,
                ),
                startTest: StartCrashTestUseCase(service: service),
              )..start(),
              child: const CrashAlertCard(),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  final toggle = find.byKey(const Key('crash_alert_switch'));

  testWidgets('shows only the switch while off', (tester) async {
    await pump(tester);

    expect(toggle, findsOneWidget);
    expect(find.byKey(const Key('crash_alert_test')), findsNothing);
    expect(find.byKey(const Key('crash_alert_add')), findsNothing);
  });

  testWidgets('turning on explains the limits and needs confirmation', (
    tester,
  ) async {
    await pump(tester);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(find.textContaining('best effort'), findsOneWidget);
    expect(find.textContaining('false alarm'), findsOneWidget);
    expect(find.textContaining('not an emergency service'), findsOneWidget);
    expect(find.textContaining('never dials'), findsOneWidget);
    expect(find.textContaining('Saddle texts your contacts'), findsOneWidget);
    expect(local.enabled, isFalse);

    await tester.tap(find.byKey(const Key('crash_alert_explain_cancel')));
    await tester.pumpAndSettle();
    expect(local.enabled, isFalse);

    await tester.tap(toggle);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('crash_alert_explain_confirm')));
    await tester.pumpAndSettle();

    expect(local.enabled, isTrue);
    expect(find.byKey(const Key('crash_alert_empty')), findsOneWidget);
  });

  testWidgets('the iPhone explanation says it cannot text by itself', (
    tester,
  ) async {
    await pump(tester, platform: TargetPlatform.iOS);
    await tester.tap(toggle);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('does not let apps send texts on their own'),
      findsOneWidget,
    );
    expect(find.textContaining('lock screen'), findsOneWidget);
    expect(find.textContaining('Saddle texts your contacts'), findsNothing);
  });

  testWidgets('adds a contact by hand and lists it', (tester) async {
    local.enabled = true;
    await pump(tester);

    await tester.tap(find.byKey(const Key('crash_alert_add')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('crash_alert_contact_save')));
    await tester.pumpAndSettle();
    expect(find.text('Enter a name'), findsOneWidget);
    expect(find.text('Enter a valid phone number'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('crash_alert_contact_name')),
      'Mum',
    );
    await tester.enterText(
      find.byKey(const Key('crash_alert_contact_number')),
      '984 100 0001',
    );
    await tester.tap(find.byKey(const Key('crash_alert_contact_save')));
    await tester.pumpAndSettle();

    expect(find.text('Mum'), findsOneWidget);
    expect(find.text('9841000001'), findsOneWidget);
    expect(local.contacts.single.number, '9841000001');
  });

  testWidgets('removes a contact', (tester) async {
    local
      ..enabled = true
      ..contacts = [
        const EmergencyContactModel(id: '7', name: 'Sam', number: '9841000002'),
      ];
    await pump(tester);

    await tester.tap(find.byKey(const Key('crash_alert_remove_7')));
    await tester.pumpAndSettle();

    expect(find.text('Sam'), findsNothing);
    expect(local.contacts, isEmpty);
  });

  testWidgets('hides the add button at five contacts', (tester) async {
    local
      ..enabled = true
      ..contacts = [
        for (var i = 0; i < 5; i++)
          EmergencyContactModel(id: '$i', name: 'P$i', number: '98410000$i$i'),
      ];
    await pump(tester);

    expect(find.byKey(const Key('crash_alert_add')), findsNothing);
    expect(find.byKey(const Key('crash_alert_test')), findsOneWidget);
  });

  testWidgets('the test button starts a test countdown', (tester) async {
    local.enabled = true;
    await pump(tester);

    await tester.tap(find.byKey(const Key('crash_alert_test')));
    await tester.pump();

    verify(service.startTest).called(1);
    expect(find.textContaining('Nobody is messaged or called'), findsOneWidget);
  });

  testWidgets('fits a small screen at large text', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    local
      ..enabled = true
      ..contacts = [
        const EmergencyContactModel(
          id: '1',
          name: 'A contact with a long name',
          number: '+9779841000001',
        ),
      ];
    await pump(tester, textScale: 2);

    expect(tester.takeException(), isNull);
  });
}
