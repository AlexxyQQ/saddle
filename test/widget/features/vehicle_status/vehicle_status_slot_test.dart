// ignore_for_file: avoid_hardcoded_strings_in_widgets

import 'package:auto_route/auto_route.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/composition/vehicle_status_slot.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_status/domain/entities/vehicle_status.dart';
import 'package:saddle/features/vehicle_status/presentation/bloc/vehicle_status_bloc.dart';
import 'package:saddle/features/vehicle_status/presentation/enums/vehicle_status_load.dart';

import '../../helpers/test_app.dart';

class _MockVehicleStatusBloc
    extends MockBloc<VehicleStatusEvent, VehicleStatusState>
    implements VehicleStatusBloc {}

void main() {
  setUpAll(loadTestTranslations);

  Future<void> pumpSlot(
    WidgetTester tester, {
    required VehicleStatusBloc bloc,
  }) async {
    final locator = GetIt.asNewInstance()
      ..registerFactory<VehicleStatusBloc>(() => bloc);
    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(
          name: 'HomeRoute',
          path: '/',
          initial: true,
          builder: (_, _) => const Scaffold(body: VehicleStatusSlot()),
        ),
        NamedRouteDef(
          name: VehicleStatusRoute.name,
          path: '/vehicle-status',
          builder: (_, _) =>
              const Scaffold(body: Text('status_target', key: Key('target'))),
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router.config(), locator: locator));
    await tester.pumpAndSettle();
  }

  testWidgets('shows live summary and navigates to VehicleStatusRoute on tap', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final bloc = _MockVehicleStatusBloc();
    whenListen(
      bloc,
      const Stream<VehicleStatusState>.empty(),
      initialState: const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: VehicleStatus(
          model: VehicleModel.apacheRr310,
          link: VehicleLinkStatus.connected,
          telemetry: VehicleTelemetry(speedKmh: 50),
        ),
      ),
    );
    await pumpSlot(tester, bloc: bloc);

    expect(find.byKey(const Key('dashboard_vehicle_status')), findsOneWidget);
    expect(
      find.bySemanticsIdentifier('dashboard_vehicle_status'),
      findsOneWidget,
    );
    expect(find.text('Vehicle status'), findsOneWidget);
    expect(find.text('Live readings from cluster'), findsOneWidget);
    verify(() => bloc.add(const VehicleStatusStarted())).called(1);

    await tester.tap(find.byKey(const Key('dashboard_vehicle_status')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('target')), findsOneWidget);
    handle.dispose();
  });

  testWidgets('shows offline summary when disconnected with no data', (
    tester,
  ) async {
    final bloc = _MockVehicleStatusBloc();
    whenListen(
      bloc,
      const Stream<VehicleStatusState>.empty(),
      initialState: const VehicleStatusState(
        load: VehicleStatusLoad.ready,
        status: VehicleStatus(
          model: VehicleModel.jupiterU279,
          link: VehicleLinkStatus.disconnected,
          telemetry: VehicleTelemetry(),
        ),
      ),
    );
    await pumpSlot(tester, bloc: bloc);

    expect(find.text('Connect to view live readings'), findsOneWidget);
  });
}
