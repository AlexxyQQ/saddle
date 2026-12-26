// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/theme/app_theme.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/presentation/design/design.dart';
import 'package:saddle/core/services/vehicle/domain/entities/tyre_reading.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_warning.dart';
import 'package:saddle/features/vehicle_status/domain/entities/lap_record.dart';
import 'package:saddle/features/vehicle_status/domain/entities/track_records.dart';
import 'package:saddle/features/vehicle_status/domain/entities/vehicle_status.dart';
import 'package:saddle/features/vehicle_status/presentation/bloc/vehicle_status_bloc.dart';
import 'package:saddle/features/vehicle_status/presentation/enums/vehicle_status_load.dart';
import 'package:saddle/features/vehicle_status/presentation/views/screens/vehicle_status_screen.dart';

import '../../helpers/test_app.dart';

class _MockVehicleStatusBloc
    extends MockBloc<VehicleStatusEvent, VehicleStatusState>
    implements VehicleStatusBloc {}

void main() {
  setUpAll(loadTestTranslations);

  _MockVehicleStatusBloc mockBloc(
    VehicleStatusState initial, {
    Stream<VehicleStatusState> stream = const Stream.empty(),
  }) {
    final bloc = _MockVehicleStatusBloc();
    whenListen(bloc, stream, initialState: initial);
    return bloc;
  }

  Widget screen({required VehicleStatusBloc bloc, double textScale = 1}) =>
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: MediaQueryData(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: true,
          ),
          child: BlocProvider<VehicleStatusBloc>.value(
            value: bloc,
            child: const VehicleStatusScreen(),
          ),
        ),
      );

  const apacheFullStatus = VehicleStatus(
    model: VehicleModel.apacheRr310,
    link: VehicleLinkStatus.connected,
    telemetry: VehicleTelemetry(
      speedKmh: 72,
      rpm: 6500,
      gear: 4,
      rideMode: 2,
      throttleRaw: 55,
      leanAngle: 28,
      instantMileage: 31,
      averageEconomyKmpl: 34,
      warnings: {VehicleWarning.lowFuel, VehicleWarning.neutral},
      serviceReminder: 2,
      milCode: 5,
      engineTemp: 90,
      intakeTemp: 30,
      batteryVoltage: 127,
      engineLoad: 40,
      engineRunTime: 185,
      frontTyre: TyreReading(
        pressureTenths: 290,
        temperatureRaw: 72,
        batteryRaw: 30,
      ),
      rearTyre: TyreReading(
        pressureTenths: 320,
        temperatureRaw: 76,
        batteryRaw: 29,
      ),
      tripTenths: 145,
      tripA: 42,
      tripB: 15,
      averageSpeedKmh: 41,
      topSpeedKmh: 112,
      tripDistanceTenths: 210,
      tripTimeMinutes: 35,
      tripFuelTenths: 18,
      tripMileage: 32,
      zeroToSixtyTenths: 34,
      raceBestLapCs: 6105,
      raceTopSpeedKmh: 146,
      raceAverageKmh: 82,
    ),
    laps: [
      LapRecord(number: 1, timeCs: 6420),
      LapRecord(number: 2, timeCs: 6105),
    ],
    records: TrackRecords(
      bestLapCs: 6105,
      bestZeroToSixtyTenths: 34,
      topSpeedKmh: 146,
    ),
    maxLeanAngle: 36,
  );

  testWidgets('renders loading skeleton while loading', (tester) async {
    final bloc = mockBloc(const VehicleStatusState());
    await tester.pumpWidget(screen(bloc: bloc));

    expect(find.byKey(const Key('vehicle_status_loading')), findsOneWidget);
    expect(find.byType(SaddleSkeleton), findsWidgets);
    expect(find.byKey(const Key('vehicle_status_reset_session')), findsNothing);
  });

  testWidgets('renders error view with accessible retry action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final bloc = mockBloc(
      const VehicleStatusState(
        load: VehicleStatusLoad.failure,
        failure: Failure.unknown(),
      ),
    );
    await tester.pumpWidget(screen(bloc: bloc));
    await tester.pumpAndSettle();

    final retry = find.byKey(const Key('vehicle_status_retry'));
    expect(retry, findsOneWidget);
    expect(find.bySemanticsIdentifier('vehicle_status_retry'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    await tester.tap(retry);
    verify(() => bloc.add(const VehicleStatusStarted())).called(1);
    handle.dispose();
  });

  testWidgets('renders unavailable, waiting, and unsupported empty states', (
    tester,
  ) async {
    final unavailableBloc = mockBloc(
      const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: VehicleStatus(
          model: VehicleModel.apacheRr310,
          link: VehicleLinkStatus.disconnected,
          telemetry: VehicleTelemetry(),
        ),
      ),
    );
    await tester.pumpWidget(screen(bloc: unavailableBloc));
    await tester.pumpAndSettle();
    expect(find.text('Vehicle not connected'), findsOneWidget);
    expect(find.byKey(const Key('vehicle_status_live')), findsNothing);

    final waitingBloc = mockBloc(
      const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: VehicleStatus(
          model: VehicleModel.apacheRr310,
          link: VehicleLinkStatus.connected,
          telemetry: VehicleTelemetry(),
        ),
      ),
    );
    await tester.pumpWidget(screen(bloc: waitingBloc));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for cluster data'), findsOneWidget);

    final unsupportedBloc = mockBloc(
      const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: VehicleStatus(
          model: VehicleModel.iqubeU347,
          link: VehicleLinkStatus.connected,
          telemetry: VehicleTelemetry(speedKmh: 30),
        ),
      ),
    );
    await tester.pumpWidget(screen(bloc: unsupportedBloc));
    await tester.pumpAndSettle();
    expect(find.text('No status readings for this model'), findsOneWidget);
  });

  testWidgets('renders last-known banner and sections when disconnected', (
    tester,
  ) async {
    final bloc = mockBloc(
      const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: VehicleStatus(
          model: VehicleModel.jupiterU279,
          link: VehicleLinkStatus.disconnected,
          telemetry: VehicleTelemetry(speedKmh: 44, engineTemp: 82),
        ),
      ),
    );
    await tester.pumpWidget(screen(bloc: bloc));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('vehicle_status_banner')), findsOneWidget);
    expect(find.text('Last known readings'), findsOneWidget);
    expect(
      find.text(
        'Vehicle disconnected. Showing the last readings from this session.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const Key('vehicle_status_live')), findsOneWidget);
    expect(find.byKey(const Key('vehicle_status_health')), findsOneWidget);
    expect(find.byKey(const Key('vehicle_status_tyres')), findsNothing);
    expect(find.byKey(const Key('vehicle_status_trips')), findsNothing);
    expect(find.byKey(const Key('vehicle_status_track')), findsNothing);
    expect(find.byKey(const Key('vehicle_status_reset_session')), findsNothing);
  });

  testWidgets(
    'renders full Apache RR310 live sections, semantics, and reset session',
    (tester) async {
      final handle = tester.ensureSemantics();
      final bloc = mockBloc(
        const VehicleStatusState(
          load: VehicleStatusLoad.ready,
          status: apacheFullStatus,
        ),
      );
      await tester.pumpWidget(screen(bloc: bloc));
      await tester.pumpAndSettle();

      expect(find.text('Live readings'), findsOneWidget);
      expect(find.byKey(const Key('vehicle_status_live')), findsOneWidget);
      expect(find.byKey(const Key('vehicle_status_health')), findsOneWidget);
      expect(find.byKey(const Key('vehicle_status_tyres')), findsOneWidget);
      expect(find.byKey(const Key('vehicle_status_trips')), findsOneWidget);
      expect(find.byKey(const Key('vehicle_status_track')), findsOneWidget);
      expect(find.text('Mode 2'), findsOneWidget);
      expect(find.text('Fastest'), findsOneWidget);
      expect(find.text('1:01.05'), findsWidgets);

      expect(find.bySemanticsLabel('Warning: Low fuel'), findsOneWidget);
      expect(find.bySemanticsLabel('Indicator: Neutral'), findsOneWidget);

      final warningsSemantics = tester.widget<Semantics>(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.identifier == 'vehicle_status_warnings',
        ),
      );
      expect(warningsSemantics.properties.liveRegion, isTrue);

      final speedSemantics = tester.getSemantics(
        find.byKey(const Key('vehicle_status_speed')),
      );
      expect(speedSemantics.flagsCollection.isLiveRegion, isFalse);

      final reset = find.byKey(const Key('vehicle_status_reset_session'));
      expect(reset, findsOneWidget);
      expect(
        find.bySemanticsIdentifier('vehicle_status_reset_session'),
        findsOneWidget,
      );
      await tester.tap(reset);
      verify(() => bloc.add(const VehicleStatusSessionReset())).called(1);
      handle.dispose();
    },
  );

  testWidgets(
    'renders at double text scale on a compact phone without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final bloc = mockBloc(
        const VehicleStatusState(
          load: VehicleStatusLoad.ready,
          status: apacheFullStatus,
        ),
      );
      await tester.pumpWidget(screen(bloc: bloc, textScale: 2));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vehicle_status_live')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('shows a toast when an error occurs while ready', (tester) async {
    addTearDown(SaddleToast.reset);
    final controller = StreamController<VehicleStatusState>();
    addTearDown(controller.close);
    final bloc = mockBloc(
      const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: apacheFullStatus,
      ),
      stream: controller.stream,
    );
    await tester.pumpWidget(screen(bloc: bloc));
    await tester.pumpAndSettle();

    controller.add(
      const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: apacheFullStatus,
        failure: Failure.unknown(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Something went wrong!!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
