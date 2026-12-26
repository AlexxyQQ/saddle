import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:rxdart/rxdart.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/features/crash_alert/domain/entities/contact_delivery.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_alert_status.dart';
import 'package:saddle/features/crash_alert/domain/entities/crash_countdown.dart';
import 'package:saddle/features/crash_alert/domain/entities/emergency_contact.dart';
import 'package:saddle/features/crash_alert/domain/enums/crash_message_mode.dart';
import 'package:saddle/features/crash_alert/domain/enums/crash_phase.dart';
import 'package:saddle/features/crash_alert/domain/enums/sms_delivery_status.dart';
import 'package:saddle/features/crash_alert/domain/services/crash_alert_service.dart';
import 'package:saddle/features/crash_alert/domain/usecases/compose_crash_message_use_case.dart';
import 'package:saddle/features/crash_alert/domain/usecases/confirm_crash_ok_use_case.dart';
import 'package:saddle/features/crash_alert/domain/usecases/dismiss_crash_alert_use_case.dart';
import 'package:saddle/features/crash_alert/domain/usecases/watch_crash_alert_status_use_case.dart';
import 'package:saddle/features/crash_alert/presentation/bloc/crash_countdown_cubit.dart';
import 'package:saddle/features/crash_alert/presentation/views/widgets/crash_alert_overlay.dart';

import '../../helpers/test_app.dart';

class _Service extends Mock implements ICrashAlertService {}

const _mum = EmergencyContact(id: '1', name: 'Mum', number: '9841000001');
const _sam = EmergencyContact(id: '2', name: 'Sam', number: '9841000002');

void main() {
  late _Service service;
  late BehaviorSubject<CrashAlertStatus> status;
  var nowMs = 1000000;

  setUpAll(loadTestTranslations);

  setUp(() {
    nowMs = 1000000;
    status = BehaviorSubject.seeded(const CrashAlertStatus(), sync: true);
    service = _Service();
    when(() => service.status).thenAnswer((_) => status.stream);
    when(service.confirmOk).thenAnswer((_) async {});
    when(service.composeMessage).thenAnswer((_) async {});
    when(service.dismiss).thenAnswer((_) async {});
    addTearDown(status.close);
  });

  Future<void> pump(WidgetTester tester) async {
    final locator = GetIt.asNewInstance()
      ..registerFactory(
        () => CrashCountdownCubit(
          watchStatus: WatchCrashAlertStatusUseCase(service: service),
          confirmOk: ConfirmCrashOkUseCase(service: service),
          composeMessage: ComposeCrashMessageUseCase(service: service),
          dismiss: DismissCrashAlertUseCase(service: service),
          clock: () => nowMs,
        ),
      );
    await tester.pumpWidget(
      RepositoryProvider<GetIt>.value(
        value: locator,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const CrashAlertOverlay(
            child: Scaffold(body: SizedBox(key: Key('app_body'))),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  CrashAlertStatus counting({bool isTest = false}) => CrashAlertStatus(
    phase: CrashPhase.counting,
    isTest: isTest,
    countdown: CrashCountdown(
      startedAtMs: nowMs,
      deadlineMs: nowMs + 60000,
      isTest: isTest,
    ),
  );

  testWidgets('stays out of the way while idle', (tester) async {
    await pump(tester);

    expect(find.byKey(const Key('app_body')), findsOneWidget);
    expect(find.byKey(const Key('crash_alert_overlay')), findsNothing);
  });

  testWidgets('covers the app with a countdown and a big I am OK', (
    tester,
  ) async {
    await pump(tester);
    status.add(counting());
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('crash_alert_overlay')), findsOneWidget);
    expect(find.text('Crash detected'), findsOneWidget);
    expect(find.text('60'), findsOneWidget);
    expect(find.byKey(const Key('crash_alert_test_badge')), findsNothing);

    await tester.tap(find.byKey(const Key('crash_alert_ok')));
    verify(service.confirmOk).called(1);
  });

  testWidgets('the countdown ticks down', (tester) async {
    await pump(tester);
    status.add(counting());
    await tester.pump();
    await tester.pump();

    nowMs += 12000;
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('48'), findsOneWidget);
  });

  testWidgets('a test is labelled so nobody thinks it is real', (tester) async {
    await pump(tester);
    status.add(counting(isTest: true));
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('crash_alert_test_badge')), findsOneWidget);
  });

  testWidgets('fits a small screen at large text', (tester) async {
    tester.view.physicalSize = const Size(320, 560);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester);
    status.add(counting());
    await tester.pump();
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  testWidgets('shows what happened to each contact', (tester) async {
    await pump(tester);
    status.add(
      const CrashAlertStatus(
        phase: CrashPhase.finished,
        deliveries: [
          ContactDelivery(contact: _mum, status: SmsDeliveryStatus.sent),
          ContactDelivery(contact: _sam, status: SmsDeliveryStatus.noService),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Some messages did not go out'), findsOneWidget);
    expect(find.text('Sent'), findsOneWidget);
    expect(find.text('No signal'), findsOneWidget);
    expect(find.text('Call Mum'), findsOneWidget);
    expect(find.text('Call Sam'), findsOneWidget);
    expect(find.text('Police 100'), findsOneWidget);
    expect(find.text('Ambulance 102'), findsOneWidget);
    expect(find.text('Traffic police 103'), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('crash_alert_done')));
    await tester.tap(find.byKey(const Key('crash_alert_done')));
    verify(service.dismiss).called(1);
  });

  testWidgets('says when every contact was told', (tester) async {
    await pump(tester);
    status.add(
      const CrashAlertStatus(
        phase: CrashPhase.finished,
        deliveries: [
          ContactDelivery(contact: _mum, status: SmsDeliveryStatus.sent),
        ],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Your contacts were told'), findsOneWidget);
  });

  testWidgets('says plainly when no contact was saved', (tester) async {
    await pump(tester);
    status.add(const CrashAlertStatus(phase: CrashPhase.finished));
    await tester.pump();
    await tester.pump();

    expect(find.text('Nobody was told'), findsOneWidget);
    expect(find.text('Police 100'), findsOneWidget);
  });

  testWidgets('on iPhone it offers the prepared message', (tester) async {
    await pump(tester);
    status.add(
      const CrashAlertStatus(
        phase: CrashPhase.finished,
        messageMode: CrashMessageMode.composeSms,
        deliveries: [ContactDelivery(contact: _mum)],
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Send the message'), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('crash_alert_compose')));
    await tester.tap(find.byKey(const Key('crash_alert_compose')));
    verify(service.composeMessage).called(1);
  });

  testWidgets('a finished test says nobody was messaged and offers no calls', (
    tester,
  ) async {
    await pump(tester);
    status.add(
      const CrashAlertStatus(phase: CrashPhase.finished, isTest: true),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Test finished'), findsOneWidget);
    expect(find.text('Police 100'), findsNothing);
  });
}
