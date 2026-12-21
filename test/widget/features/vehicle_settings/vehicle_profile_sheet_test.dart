import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/presentation/design/design.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/garage_bloc.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/profile_save_status.dart';
import 'package:saddle/features/vehicle_settings/presentation/views/widgets/vehicle_profile_sheet.dart';

import '../../helpers/test_app.dart';

class _GarageBloc extends MockBloc<GarageEvent, GarageState>
    implements GarageBloc {}

void main() {
  setUpAll(() {
    loadTestTranslations();
    registerFallbackValue(const GarageStarted());
  });

  late _GarageBloc bloc;
  late StreamController<GarageState> states;

  GarageBike bike({
    VehicleModel? model = VehicleModel.ntorqU812,
    VehicleProfile profile = const VehicleProfile(),
  }) => GarageBike(
    address: 'AA:02',
    name: 'Bolt',
    added: DateTime.utc(2025),
    model: model,
    profile: profile,
  );

  GarageState stateOf(GarageBike bike, {ProfileSaveStatus? save}) =>
      GarageState(
        loaded: true,
        garage: Garage(bikes: [bike], selectedAddress: bike.address),
        profileSave: save ?? ProfileSaveStatus.idle,
      );

  setUp(() {
    bloc = _GarageBloc();
    states = StreamController<GarageState>();
  });

  tearDown(() async {
    SaddleToast.reset();
    await states.close();
  });

  Future<void> open(
    WidgetTester tester,
    GarageBike target, {
    Size size = const Size(800, 2400),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    whenListen(bloc, states.stream, initialState: stateOf(target));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: BlocProvider<GarageBloc>.value(
          value: bloc,
          child: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: TextButton(
                  key: const Key('open_sheet'),
                  onPressed: () =>
                      VehicleProfileSheet.show(context: context, bike: target),
                  child: const Icon(Icons.open_in_new),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('open_sheet')));
    await tester.pumpAndSettle();
  }

  String textOf(WidgetTester tester, String id) => tester
      .widget<EditableText>(
        find.descendant(
          of: find.byKey(Key(id)),
          matching: find.byType(EditableText),
        ),
      )
      .controller
      .text;

  Future<void> type(WidgetTester tester, String id, String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byKey(Key(id)),
        matching: find.byType(EditableText),
      ),
      text,
    );
    await tester.pump();
  }

  Future<void> tapSave(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('vehicle_profile_save')));
    await tester.pump();
  }

  testWidgets('blank details show typical values as hints for the model', (
    tester,
  ) async {
    await open(tester, bike());
    expect(find.text('Vehicle details'), findsOneWidget);
    expect(find.text('Typical for Ntorq: 5.8 L'), findsOneWidget);
    expect(find.text('Typical for Ntorq: 42 km/l'), findsOneWidget);
    expect(find.text('Typical for Ntorq: 3000 km'), findsOneWidget);
    expect(find.text('Typical for Ntorq: 6 months'), findsOneWidget);
    expect(textOf(tester, 'vehicle_profile_tank'), isEmpty);
  });

  testWidgets('use typical values fills the blanks from the model specs', (
    tester,
  ) async {
    await open(tester, bike());
    await tester.tap(find.byKey(const Key('vehicle_profile_use_typical')));
    await tester.pumpAndSettle();
    expect(textOf(tester, 'vehicle_profile_tank'), '5.8');
    expect(textOf(tester, 'vehicle_profile_kmpl'), '42');
    expect(textOf(tester, 'vehicle_profile_service_km'), '3000');
    expect(textOf(tester, 'vehicle_profile_service_months'), '6');
    expect(find.byKey(const Key('vehicle_profile_use_typical')), findsNothing);
    await tapSave(tester);
    verify(
      () => bloc.add(
        GarageProfileSaveRequested(
          'AA:02',
          const VehicleProfile().withDefaults(
            specs: VehicleModel.ntorqU812.specs,
          ),
        ),
      ),
    ).called(1);
  });

  testWidgets('saved values are prefilled and the typical button is hidden', (
    tester,
  ) async {
    await open(
      tester,
      bike(
        profile: const VehicleProfile(
          registration: 'BA 1 PA 1234',
          tankLitres: 5.8,
          ratedKmpl: 40,
          serviceIntervalKm: 3000,
          serviceIntervalMonths: 6,
        ),
      ),
    );
    expect(textOf(tester, 'vehicle_profile_registration'), 'BA 1 PA 1234');
    expect(textOf(tester, 'vehicle_profile_tank'), '5.8');
    expect(textOf(tester, 'vehicle_profile_kmpl'), '40');
    expect(find.byKey(const Key('vehicle_profile_use_typical')), findsNothing);
  });

  testWidgets('registration is upper-cased as it is typed', (tester) async {
    await open(tester, bike());
    await type(tester, 'vehicle_profile_registration', 'ba 1 pa-12!');
    expect(textOf(tester, 'vehicle_profile_registration'), 'BA 1 PA-12');
  });

  testWidgets('invalid numbers show inline errors and block saving', (
    tester,
  ) async {
    await open(tester, bike());
    await type(tester, 'vehicle_profile_tank', '99');
    await type(tester, 'vehicle_profile_kmpl', '2');
    await type(tester, 'vehicle_profile_service_km', '100');
    await type(tester, 'vehicle_profile_service_months', '40');
    await tapSave(tester);
    expect(find.text('Enter a value between 1 and 30'), findsOneWidget);
    expect(find.text('Enter a value between 5 and 150'), findsOneWidget);
    expect(find.text('Enter a value between 500 and 20000'), findsOneWidget);
    expect(find.text('Enter a value between 1 and 24'), findsOneWidget);
    verifyNever(() => bloc.add(any(that: isA<GarageProfileSaveRequested>())));
  });

  testWidgets('a valid form dispatches the save with every field', (
    tester,
  ) async {
    await open(tester, bike(profile: const VehicleProfile(learnedKmpl: 39.5)));
    await type(tester, 'vehicle_profile_registration', 'ba 1 pa 1234');
    await type(tester, 'vehicle_profile_purchase_odometer', '15');
    await type(tester, 'vehicle_profile_tank', '5.8');
    await type(tester, 'vehicle_profile_kmpl', '42');
    await type(tester, 'vehicle_profile_service_km', '3000');
    await type(tester, 'vehicle_profile_service_months', '6');
    await type(tester, 'vehicle_profile_last_service_odometer', '1200');
    await type(tester, 'vehicle_profile_notes', 'Blue one');
    await tapSave(tester);
    verify(
      () => bloc.add(
        const GarageProfileSaveRequested(
          'AA:02',
          VehicleProfile(
            registration: 'BA 1 PA 1234',
            purchaseOdometerKm: 15,
            tankLitres: 5.8,
            ratedKmpl: 42,
            learnedKmpl: 39.5,
            lastServiceOdometerKm: 1200,
            serviceIntervalKm: 3000,
            serviceIntervalMonths: 6,
            notes: 'Blue one',
          ),
        ),
      ),
    ).called(1);
  });

  testWidgets('dates are picked and can be cleared', (tester) async {
    await open(tester, bike());
    await tester.tap(find.byKey(const Key('vehicle_profile_insurance')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const Key('vehicle_profile_insurance_clear')),
      findsOneWidget,
    );
    await tapSave(tester);
    final event =
        verify(() => bloc.add(captureAny())).captured.single
            as GarageProfileSaveRequested;
    expect(event.profile.insuranceExpiry, isNotNull);
    await tester.tap(find.byKey(const Key('vehicle_profile_insurance_clear')));
    await tester.pump();
    expect(
      find.byKey(const Key('vehicle_profile_insurance_clear')),
      findsNothing,
    );
  });

  testWidgets('learned mileage is shown read-only with an explanation', (
    tester,
  ) async {
    await open(tester, bike(profile: const VehicleProfile(learnedKmpl: 41.25)));
    expect(find.text('Learned from your fill-ups: 41.3 km/l'), findsOneWidget);
    expect(find.textContaining('instead of the rated mileage'), findsOneWidget);
  });

  testWidgets('no learned note until the app has learned something', (
    tester,
  ) async {
    await open(tester, bike());
    expect(find.byKey(const Key('vehicle_profile_learned')), findsNothing);
  });

  testWidgets('electric scooters ask for range and hide PUC and tank', (
    tester,
  ) async {
    await open(tester, bike(model: VehicleModel.iqubeU347));
    expect(find.byKey(const Key('vehicle_profile_full_range')), findsOneWidget);
    expect(find.text('Typical for iQube: 75 km'), findsOneWidget);
    expect(find.byKey(const Key('vehicle_profile_tank')), findsNothing);
    expect(find.byKey(const Key('vehicle_profile_kmpl')), findsNothing);
    expect(find.byKey(const Key('vehicle_profile_puc')), findsNothing);
    expect(find.byKey(const Key('vehicle_profile_insurance')), findsOneWidget);
    await type(tester, 'vehicle_profile_full_range', '70');
    await tapSave(tester);
    final event =
        verify(() => bloc.add(captureAny())).captured.single
            as GarageProfileSaveRequested;
    expect(event.profile.fullRangeKm, 70);
    expect(event.profile.tankLitres, isNull);
  });

  testWidgets('a successful save toasts and closes the sheet', (tester) async {
    final target = bike();
    await open(tester, target);
    states
      ..add(stateOf(target, save: ProfileSaveStatus.saving))
      ..add(stateOf(target, save: ProfileSaveStatus.saved));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Vehicle details saved'), findsOneWidget);
    expect(find.byKey(const Key('vehicle_profile_save')), findsNothing);
  });

  testWidgets('a failed save shows an error toast and keeps the sheet', (
    tester,
  ) async {
    final target = bike();
    await open(tester, target);
    states.add(
      stateOf(target, save: ProfileSaveStatus.failed).copyWith(
        profileFailure: const Failure(
          messageKey: 'errors.storage',
          type: FailureType.storage,
          serverMessage: 'Disk is full',
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('Disk is full'), findsOneWidget);
    expect(find.byKey(const Key('vehicle_profile_save')), findsOneWidget);
  });

  testWidgets('the save button shows progress and cannot be pressed twice', (
    tester,
  ) async {
    final target = bike();
    await open(tester, target);
    states.add(stateOf(target, save: ProfileSaveStatus.saving));
    await tester.pump();
    await tester.pump();
    expect(
      tester
          .widget<SaddleButton>(find.byKey(const Key('vehicle_profile_save')))
          .onPressed,
      isNull,
    );
  });

  testWidgets('closing without edits dismisses straight away', (tester) async {
    await open(tester, bike());
    await tester.tap(find.byKey(const Key('vehicle_profile_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle_profile_save')), findsNothing);
    expect(find.text('Discard changes?'), findsNothing);
  });

  testWidgets('closing with unsaved edits asks before discarding', (
    tester,
  ) async {
    await open(tester, bike());
    await type(tester, 'vehicle_profile_tank', '6');
    await tester.tap(find.byKey(const Key('vehicle_profile_close')));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('vehicle_profile_discard_cancel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle_profile_save')), findsOneWidget);
    expect(textOf(tester, 'vehicle_profile_tank'), '6');
    await tester.tap(find.byKey(const Key('vehicle_profile_close')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('vehicle_profile_discard')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle_profile_save')), findsNothing);
    verifyNever(() => bloc.add(any(that: isA<GarageProfileSaveRequested>())));
  });

  testWidgets('controls carry semantics identifiers', (tester) async {
    await open(tester, bike());
    for (final id in [
      'vehicle_profile_close',
      'vehicle_profile_save',
      'vehicle_profile_use_typical',
      'vehicle_profile_tank',
      'vehicle_profile_insurance',
    ]) {
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.identifier == id,
        ),
        findsOneWidget,
        reason: id,
      );
    }
  });

  testWidgets('fits a small phone with large text and scrolls to the end', (
    tester,
  ) async {
    await open(
      tester,
      bike(profile: const VehicleProfile(learnedKmpl: 41)),
      size: const Size(320, 568),
      textScale: 2,
    );
    final notes = find.byKey(const Key('vehicle_profile_notes'));
    await tester.scrollUntilVisible(
      notes,
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('vehicle_profile_scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(notes, findsOneWidget);
    expect(find.byKey(const Key('vehicle_profile_save')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
