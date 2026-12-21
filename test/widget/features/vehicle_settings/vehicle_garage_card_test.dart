import 'package:auto_route/auto_route.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/app/router/app_router.gr.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage_bike.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/presentation/bloc/garage_bloc.dart';
import 'package:saddle/features/vehicle_settings/presentation/views/widgets/vehicle_garage_card.dart';

import '../../helpers/test_app.dart';

class _GarageBloc extends MockBloc<GarageEvent, GarageState>
    implements GarageBloc {}

void main() {
  setUpAll(() {
    loadTestTranslations();
    registerFallbackValue(const GarageStarted());
  });

  final loaded = GarageState(
    loaded: true,
    garage: Garage(
      bikes: [
        GarageBike(address: 'AA:01', name: 'Comet', added: DateTime.utc(2025)),
        GarageBike(
          address: 'AA:02',
          name: 'Bolt',
          added: DateTime.utc(2025, 2),
          model: VehicleModel.raider,
        ),
      ],
      selectedAddress: 'AA:01',
    ),
  );

  late _GarageBloc bloc;

  setUp(() => bloc = _GarageBloc());

  Widget card() => BlocProvider<GarageBloc>.value(
    value: bloc,
    child: const Scaffold(
      body: SingleChildScrollView(child: VehicleGarageCard()),
    ),
  );

  Future<RootStackRouter> pump(WidgetTester tester, GarageState state) async {
    whenListen(bloc, const Stream<GarageState>.empty(), initialState: state);
    final router = RootStackRouter.build(
      routes: [
        NamedRouteDef(name: 'GarageHost', path: '/', builder: (_, _) => card()),
        NamedRouteDef(
          name: OnboardingRoute.name,
          path: '/onboarding',
          builder: (_, _) => const AutoRouter(),
          children: [
            NamedRouteDef(
              name: OnboardingPairingRoute.name,
              path: 'pairing',
              builder: (_, _) => const SizedBox(key: Key('pairing_page')),
            ),
          ],
        ),
      ],
    );
    await tester.pumpWidget(routerApp(router.config()));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> openMenu(WidgetTester tester, String action) async {
    await tester.tap(find.byKey(const Key('garage_bike_AA02_menu')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(Key('garage_bike_AA02_$action')));
    await tester.pumpAndSettle();
  }

  testWidgets('lists every scooter and marks the one in use', (tester) async {
    await pump(tester, loaded);
    expect(find.text('Comet'), findsOneWidget);
    expect(find.text('Bolt'), findsOneWidget);
    expect(find.text('AA:01 · In use'), findsOneWidget);
    expect(find.byKey(const Key('garage_empty')), findsNothing);
    expect(
      tester.getSemantics(find.byKey(const Key('garage_bike_AA01'))),
      isSemantics(isSelected: true, label: 'Comet\nAA:01 · In use'),
    );
  });

  testWidgets('an empty garage says so once loaded', (tester) async {
    await pump(tester, const GarageState(loaded: true));
    expect(find.byKey(const Key('garage_empty')), findsOneWidget);
    expect(find.text('No scooters paired yet.'), findsOneWidget);
  });

  testWidgets('tapping another scooter switches to it', (tester) async {
    await pump(tester, loaded);
    await tester.tap(find.byKey(const Key('garage_bike_AA02')));
    verify(() => bloc.add(const GarageBikeSelected('AA:02'))).called(1);
    await tester.tap(find.byKey(const Key('garage_bike_AA01')));
    verifyNever(() => bloc.add(const GarageBikeSelected('AA:01')));
  });

  testWidgets('rename asks for a new name', (tester) async {
    await pump(tester, loaded);
    await openMenu(tester, 'rename');
    expect(find.text('Bolt'), findsNWidgets(2));
    await tester.enterText(
      find.byKey(const Key('garage_rename_field')),
      ' Zippy ',
    );
    await tester.tap(find.byKey(const Key('garage_rename_field_save')));
    await tester.pumpAndSettle();
    verify(() => bloc.add(const GarageBikeRenamed('AA:02', 'Zippy'))).called(1);
  });

  testWidgets('a cancelled or blank rename changes nothing', (tester) async {
    await pump(tester, loaded);
    await openMenu(tester, 'rename');
    await tester.tap(find.byKey(const Key('garage_rename_field_cancel')));
    await tester.pumpAndSettle();
    await openMenu(tester, 'rename');
    await tester.enterText(find.byKey(const Key('garage_rename_field')), '  ');
    await tester.tap(find.byKey(const Key('garage_rename_field_save')));
    await tester.pumpAndSettle();
    verifyNever(() => bloc.add(any(that: isA<GarageBikeRenamed>())));
  });

  testWidgets('remove asks for confirmation', (tester) async {
    await pump(tester, loaded);
    await openMenu(tester, 'remove');
    expect(find.text('Remove Bolt from the garage?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('garage_remove_confirm_cancel')));
    await tester.pumpAndSettle();
    verifyNever(() => bloc.add(any(that: isA<GarageBikeRemoved>())));
    await openMenu(tester, 'remove');
    await tester.tap(find.byKey(const Key('garage_remove_confirm')));
    await tester.pumpAndSettle();
    verify(() => bloc.add(const GarageBikeRemoved('AA:02'))).called(1);
  });

  testWidgets('add scooter opens the pairing flow', (tester) async {
    final router = await pump(tester, loaded);
    await tester.tap(find.byKey(const Key('garage_add')));
    await tester.pumpAndSettle();
    expect(router.stack.map((page) => page.name), [
      'GarageHost',
      OnboardingRoute.name,
    ]);
    expect(find.byKey(const Key('pairing_page')), findsOneWidget);
  });

  testWidgets('controls carry their semantics ids', (tester) async {
    await pump(tester, loaded);
    for (final id in ['garage_add', 'garage_bike_AA01', 'garage_bike_AA02']) {
      expect(
        find.byWidgetPredicate(
          (widget) => widget is Semantics && widget.properties.identifier == id,
        ),
        findsOneWidget,
      );
    }
  });

  final complete = GarageState(
    loaded: true,
    garage: Garage(
      bikes: [
        GarageBike(
          address: 'AA:01',
          name: 'Comet',
          added: DateTime.utc(2025),
          profile: const VehicleProfile(
            registration: 'BA 1 PA 1234',
            tankLitres: 5.8,
            ratedKmpl: 42,
            lastServiceOdometerKm: 2000,
            serviceIntervalKm: 3000,
          ),
        ),
      ],
      selectedAddress: 'AA:01',
    ),
  );

  testWidgets('incomplete scooters carry a complete-details badge', (
    tester,
  ) async {
    await pump(tester, loaded);
    expect(find.text('Complete details'), findsNWidgets(2));
    expect(
      find.byKey(const Key('garage_bike_AA01_incomplete')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('garage_bike_AA02_incomplete')),
      findsOneWidget,
    );
  });

  testWidgets('a scooter with its essentials has no badge and a summary', (
    tester,
  ) async {
    await pump(tester, complete);
    expect(find.text('Complete details'), findsNothing);
    expect(find.byKey(const Key('garage_bike_AA01_incomplete')), findsNothing);
    expect(
      find.text(
        'BA 1 PA 1234 · AA:01 · In use\n5.8 L · 42 km/l · Service at 5,000 km',
      ),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('garage_bike_AA01_details_button')),
      findsOneWidget,
    );
  });

  testWidgets('the vehicle details menu entry opens the editor', (
    tester,
  ) async {
    await pump(tester, loaded);
    await openMenu(tester, 'details');
    expect(find.byKey(const Key('vehicle_profile_save')), findsOneWidget);
    expect(find.text('Typical for Raider: 10 L'), findsOneWidget);
  });

  testWidgets('the details button and the badge open the editor too', (
    tester,
  ) async {
    await pump(tester, loaded);
    await tester.tap(find.byKey(const Key('garage_bike_AA01_details_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle_profile_save')), findsOneWidget);
    await tester.tap(find.byKey(const Key('vehicle_profile_close')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle_profile_save')), findsNothing);
    await tester.tap(find.byKey(const Key('garage_bike_AA02_incomplete')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('vehicle_profile_save')), findsOneWidget);
  });

  testWidgets('details controls carry semantics ids', (tester) async {
    await pump(tester, loaded);
    for (final id in [
      'garage_bike_AA01_details_button',
      'garage_bike_AA01_incomplete',
      'garage_bike_AA02_details_button',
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
}
