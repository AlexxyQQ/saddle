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
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_display_info.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_settings.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/garage_bloc.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/vehicle_settings_bloc.dart';
import 'package:saddle/features/vehicle_settings/presentation/enums/vehicle_settings_status.dart';
import 'package:saddle/features/vehicle_settings/presentation/views/screens/vehicle_settings_screen.dart';

import '../../helpers/test_app.dart';

class _Bloc extends MockBloc<VehicleSettingsEvent, VehicleSettingsState>
    implements VehicleSettingsBloc {}

class _GarageBloc extends MockBloc<GarageEvent, GarageState>
    implements GarageBloc {}

void main() {
  setUpAll(loadTestTranslations);

  final garage = GarageState(
    loaded: true,
    garage: Garage(
      bikes: [
        GarageBike(address: 'AA:01', name: 'Comet', added: DateTime.utc(2025)),
        GarageBike(
          address: 'AA:02',
          name: 'Bolt',
          added: DateTime.utc(2025, 2),
          model: VehicleModel.values.first,
        ),
      ],
      selectedAddress: 'AA:01',
    ),
  );

  Future<_Bloc> pump(
    WidgetTester tester,
    VehicleSettingsState state, {
    _GarageBloc? garageBloc,
  }) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final bloc = _Bloc();
    whenListen(
      bloc,
      const Stream<VehicleSettingsState>.empty(),
      initialState: state,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(2)),
          child: MultiBlocProvider(
            providers: [
              BlocProvider<VehicleSettingsBloc>.value(value: bloc),
              BlocProvider<GarageBloc>.value(
                value: garageBloc ?? (_GarageBloc()..stub(garage)),
              ),
            ],
            child: const VehicleSettingsScreen(),
          ),
        ),
      ),
    );
    return bloc;
  }

  Future<void> reveal(WidgetTester tester, Finder finder) async {
    await tester.scrollUntilVisible(
      finder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('loading, empty and error states', (tester) async {
    await pump(tester, const VehicleSettingsState());
    expect(find.byType(SaddleSkeleton), findsWidgets);
    await pump(
      tester,
      const VehicleSettingsState(status: VehicleSettingsStatus.empty),
    );
    expect(find.byKey(const Key('vehicle_settings_message')), findsOneWidget);
    final bloc = await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.failure,
        failure: Failure.unknown(),
      ),
    );
    await reveal(tester, find.text('Retry'));
    await tester.tap(find.text('Retry'));
    verify(() => bloc.add(const VehicleSettingsStarted())).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the form edits settings and sends them', (tester) async {
    final bloc = await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.ready,
        settings: VehicleSettings(vehicleName: 'LCD'),
        info: VehicleDisplayInfo(
          model: VehicleModel.ntorqU812,
          connected: true,
          modelCode: 0x27,
          softwareVersion: 12,
        ),
      ),
    );
    expect(find.byKey(const Key('vehicle_settings_form')), findsOneWidget);
    expect(find.byKey(const Key('vehicle_settings_reported')), findsOneWidget);
    final series = find.byKey(const Key('vehicle_settings_series_raider'));
    await reveal(tester, series);
    await tester.tap(series);
    await tester.pumpAndSettle();
    final raider = find.byKey(const Key('vehicle_settings_model_raider'));
    await reveal(tester, raider);
    await tester.tap(raider);
    verify(
      () => bloc.add(const VehicleSettingsModelPicked(VehicleModel.raider)),
    ).called(1);
    final rider = find.byKey(const Key('vehicle_settings_rider_name'));
    await reveal(tester, rider);
    await tester.enterText(rider, 'Ayaan');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    verify(
      () => bloc.add(const VehicleSettingsRiderNameChanged('Ayaan')),
    ).called(1);
    final toggle = find.byKey(const Key('vehicle_settings_overspeed_switch'));
    await reveal(tester, toggle);
    await tester.tap(toggle);
    verify(
      () => bloc.add(const VehicleSettingsOverspeedToggled(true)),
    ).called(1);
    final sendButton = find.byKey(const Key('vehicle_settings_send'));
    await reveal(tester, sendButton);
    await tester.tap(sendButton);
    verify(() => bloc.add(const VehicleSettingsSendRequested())).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('send is disabled while offline', (tester) async {
    await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.ready,
        settings: VehicleSettings(vehicleName: 'LCD'),
      ),
    );
    final sendButton = find.byKey(const Key('vehicle_settings_send'));
    await reveal(tester, sendButton);
    expect(tester.widget<SaddleButton>(sendButton).onPressed, isNull);
  });

  testWidgets('ride assist switches and the reject message', (tester) async {
    final bloc = await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.ready,
        settings: VehicleSettings(vehicleName: 'LCD', rejectSms: true),
      ),
    );
    for (final (id, event) in [
      (
        'vehicle_settings_turns_switch',
        const VehicleSettingsTurnsToggled(false),
      ),
      (
        'vehicle_settings_caller_switch',
        const VehicleSettingsCallerToggled(false),
      ),
      (
        'vehicle_settings_call_buttons_switch',
        const VehicleSettingsCallButtonsToggled(false),
      ),
      (
        'vehicle_settings_reject_sms_switch',
        const VehicleSettingsRejectSmsToggled(false),
      ),
    ]) {
      final toggle = find.byKey(Key(id));
      await reveal(tester, toggle);
      await tester.tap(toggle);
      verify(() => bloc.add(event)).called(1);
    }
    final message = find.byKey(const Key('vehicle_settings_reject_message'));
    await reveal(tester, message);
    await tester.enterText(message, 'On the scooter');
    verify(
      () =>
          bloc.add(const VehicleSettingsRejectMessageChanged('On the scooter')),
    ).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the reject message is locked without handlebar control', (
    tester,
  ) async {
    await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.ready,
        settings: VehicleSettings(
          vehicleName: 'LCD',
          callButtons: false,
          rejectSms: true,
        ),
      ),
    );
    final message = find.byKey(const Key('vehicle_settings_reject_message'));
    await reveal(tester, message);
    expect(
      tester
          .widget<TextField>(
            find.descendant(of: message, matching: find.byType(TextField)),
          )
          .enabled,
      isFalse,
    );
    final sms = find.byKey(const Key('vehicle_settings_reject_sms_switch'));
    expect(
      tester
          .widget<SaddleSwitch>(
            find.descendant(of: sms, matching: find.byType(SaddleSwitch)),
          )
          .onChanged,
      isNull,
    );
  });

  testWidgets('the garage shows with the form and when nothing is paired', (
    tester,
  ) async {
    await pump(
      tester,
      const VehicleSettingsState(status: VehicleSettingsStatus.empty),
    );
    await reveal(tester, find.byKey(const Key('garage_add')));
    expect(find.byKey(const Key('vehicle_garage')), findsOneWidget);
    expect(find.text('Comet'), findsOneWidget);
    await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.ready,
        settings: VehicleSettings(vehicleName: 'LCD'),
      ),
    );
    await tester.pumpAndSettle();
    await reveal(tester, find.byKey(const Key('garage_add')));
    expect(find.byKey(const Key('vehicle_garage')), findsOneWidget);
  });

  testWidgets('switching scooters reloads the settings', (tester) async {
    final garageBloc = _GarageBloc();
    final changes = StreamController<GarageState>();
    addTearDown(changes.close);
    whenListen(garageBloc, changes.stream, initialState: garage);
    final bloc = await pump(
      tester,
      const VehicleSettingsState(status: VehicleSettingsStatus.empty),
      garageBloc: garageBloc,
    );
    changes.add(garage.copyWith(garage: garage.garage.copyWith()));
    await tester.pumpAndSettle();
    verifyNever(() => bloc.add(const VehicleSettingsStarted()));
    changes.add(
      garage.copyWith(garage: garage.garage.copyWith(selectedAddress: 'AA:02')),
    );
    await tester.pumpAndSettle();
    verify(() => bloc.add(const VehicleSettingsStarted())).called(1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a garage failure shows a snackbar', (tester) async {
    final garageBloc = _GarageBloc();
    final changes = StreamController<GarageState>();
    addTearDown(changes.close);
    whenListen(garageBloc, changes.stream, initialState: garage);
    final bloc = await pump(
      tester,
      const VehicleSettingsState(status: VehicleSettingsStatus.empty),
      garageBloc: garageBloc,
    );
    changes.add(garage.copyWith(failure: const Failure.unknown()));
    await tester.pump();
    expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
    verifyNever(() => bloc.add(const VehicleSettingsStarted()));
  });

  testWidgets('a scooter missing its details gets a prompt to add them', (
    tester,
  ) async {
    await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.ready,
        settings: VehicleSettings(vehicleName: 'LCD'),
      ),
    );
    final prompt = find.byKey(const Key('vehicle_profile_prompt'));
    expect(prompt, findsOneWidget);
    expect(
      find.text(
        'Add your vehicle details for accurate range and service reminders.',
      ),
      findsOneWidget,
    );
    final action = find.byKey(const Key('vehicle_profile_prompt_action'));
    await reveal(tester, action);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle_profile_save')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('no prompt once the essentials are filled in', (tester) async {
    final complete = GarageState(
      loaded: true,
      garage: Garage(
        bikes: [
          GarageBike(
            address: 'AA:01',
            name: 'Comet',
            added: DateTime.utc(2025),
            profile: const VehicleProfile(tankLitres: 5.8, ratedKmpl: 42),
          ),
        ],
        selectedAddress: 'AA:01',
      ),
    );
    await pump(
      tester,
      const VehicleSettingsState(
        status: VehicleSettingsStatus.ready,
        settings: VehicleSettings(vehicleName: 'LCD'),
      ),
      garageBloc: _GarageBloc()..stub(complete),
    );
    expect(find.byKey(const Key('vehicle_profile_prompt')), findsNothing);
  });
}

extension on _GarageBloc {
  void stub(GarageState state) =>
      whenListen(this, const Stream<GarageState>.empty(), initialState: state);
}
