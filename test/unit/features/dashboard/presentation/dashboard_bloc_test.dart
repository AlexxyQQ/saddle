import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/core/services/vehicle/domain/entities/paired_vehicle.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_telemetry.dart';
import 'package:saddle/core/services/vehicle/domain/enums/range_source.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_link_status.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/dashboard/domain/entities/parked_spot.dart';
import 'package:saddle/features/dashboard/domain/entities/telemetry_snapshot.dart';
import 'package:saddle/features/dashboard/domain/usecases/connect_vehicle_session_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/disconnect_vehicle_session_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/get_last_parked_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/get_last_telemetry_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/get_paired_vehicle_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/record_parking_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/watch_vehicle_profile_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/watch_vehicle_status_use_case.dart';
import 'package:saddle/features/dashboard/domain/usecases/watch_vehicle_telemetry_use_case.dart';
import 'package:saddle/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:saddle/features/dashboard/presentation/models/range_smoother.dart';

import '../../../../widget/helpers/test_app.dart';

class MockGetPairedVehicle extends Mock implements GetPairedVehicleUseCase {}

class MockGetLastTelemetry extends Mock implements GetLastTelemetryUseCase {}

class MockGetLastParked extends Mock implements GetLastParkedUseCase {}

class MockWatchVehicleStatus extends Mock
    implements WatchVehicleStatusUseCase {}

class MockWatchVehicleTelemetry extends Mock
    implements WatchVehicleTelemetryUseCase {}

class MockWatchVehicleProfile extends Mock
    implements WatchVehicleProfileUseCase {}

class MockConnectVehicleSession extends Mock
    implements ConnectVehicleSessionUseCase {}

class MockDisconnectVehicleSession extends Mock
    implements DisconnectVehicleSessionUseCase {}

class MockRecordParking extends Mock implements RecordParkingUseCase {}

void main() {
  setUpAll(loadTestTranslations);
  const vehicle = PairedVehicle(address: 'unit', name: 'Comet');
  const snapshot = VehicleTelemetry(fuelStep: 5, odometerTenths: 14280);
  final savedAt = DateTime.utc(2025, 1, 1, 1, 30);
  final spot = ParkedSpot(
    parkedAt: DateTime.utc(2025),
    latitude: 27,
    longitude: 85,
  );
  var rangeHold = RangeSmoother.hold;
  late MockGetPairedVehicle getPairedVehicle;
  late MockGetLastTelemetry getLastTelemetry;
  late MockGetLastParked getLastParked;
  late MockWatchVehicleStatus watchVehicleStatus;
  late MockWatchVehicleTelemetry watchVehicleTelemetry;
  late MockWatchVehicleProfile watchVehicleProfile;
  late MockConnectVehicleSession connectVehicleSession;
  late MockDisconnectVehicleSession disconnectVehicleSession;
  late MockRecordParking recordParking;
  late StreamController<VehicleLinkStatus> status;
  late StreamController<VehicleTelemetry> telemetry;
  late StreamController<VehicleProfile> profile;
  setUp(() {
    rangeHold = RangeSmoother.hold;
    getPairedVehicle = MockGetPairedVehicle();
    getLastTelemetry = MockGetLastTelemetry();
    getLastParked = MockGetLastParked();
    watchVehicleStatus = MockWatchVehicleStatus();
    watchVehicleTelemetry = MockWatchVehicleTelemetry();
    watchVehicleProfile = MockWatchVehicleProfile();
    connectVehicleSession = MockConnectVehicleSession();
    disconnectVehicleSession = MockDisconnectVehicleSession();
    recordParking = MockRecordParking();
    status = StreamController.broadcast(sync: true);
    telemetry = StreamController.broadcast(sync: true);
    profile = StreamController.broadcast(sync: true);
    when(getPairedVehicle.call).thenAnswer((_) async => const Right(vehicle));
    when(getLastTelemetry.call).thenAnswer(
      (_) async =>
          Right(TelemetrySnapshot(telemetry: snapshot, savedAt: savedAt)),
    );
    when(getLastParked.call).thenAnswer((_) async => Right(spot));
    when(watchVehicleTelemetry.call).thenAnswer((_) => telemetry.stream);
    when(watchVehicleProfile.call).thenAnswer((_) => profile.stream);
    when(watchVehicleStatus.call).thenAnswer((_) => status.stream);
    when(connectVehicleSession.call).thenAnswer((_) async => const Right(null));
    when(
      disconnectVehicleSession.call,
    ).thenAnswer((_) async => const Right(null));
    when(
      recordParking.call,
    ).thenAnswer((_) async => Right(spot.copyWith(place: 'Garage')));
  });
  tearDown(() async {
    await status.close();
    await telemetry.close();
    await profile.close();
  });
  DashboardBloc build() => DashboardBloc(
    getPairedVehicle: getPairedVehicle,
    getLastTelemetry: getLastTelemetry,
    getLastParked: getLastParked,
    watchVehicleStatus: watchVehicleStatus,
    watchVehicleTelemetry: watchVehicleTelemetry,
    watchVehicleProfile: watchVehicleProfile,
    connectVehicleSession: connectVehicleSession,
    disconnectVehicleSession: disconnectVehicleSession,
    recordParking: recordParking,
    now: () => DateTime.utc(2025, 1, 1, 2),
    rangeHold: rangeHold,
  );
  Future<void> start(DashboardBloc bloc) async {
    bloc.add(const DashboardStarted());
    await Future<void>.delayed(Duration.zero);
  }

  blocTest<DashboardBloc, DashboardState>(
    'loads saved data and connects a paired vehicle',
    build: build,
    act: start,
    verify: (bloc) {
      expect(bloc.state.vehicle, vehicle);
      expect(bloc.state.telemetry, snapshot);
      expect(bloc.state.lastKnownAt, savedAt);
      expect(bloc.state.lastKnownLabel, 'Last known · 30m ago');
      expect(bloc.state.parked, spot);
      expect(bloc.state.age, '2h ago');
      verify(connectVehicleSession.call).called(1);
    },
  );
  blocTest<DashboardBloc, DashboardState>(
    'toggle connects, stops a search, and disconnects an active session',
    build: build,
    act: (bloc) async {
      await start(bloc);
      bloc.add(const DashboardConnectionToggled());
      await Future<void>.delayed(Duration.zero);
      status.add(VehicleLinkStatus.connecting);
      bloc.add(const DashboardConnectionToggled());
      await Future<void>.delayed(Duration.zero);
      status.add(VehicleLinkStatus.connected);
      bloc.add(const DashboardConnectionToggled());
      await Future<void>.delayed(Duration.zero);
    },
    verify: (_) {
      verify(connectVehicleSession.call).called(2);
      verify(disconnectVehicleSession.call).called(2);
    },
  );
  blocTest<DashboardBloc, DashboardState>(
    'a dropped link that starts searching again still captures parking',
    build: build,
    act: (bloc) async {
      await start(bloc);
      status
        ..add(VehicleLinkStatus.connected)
        ..add(VehicleLinkStatus.connecting);
      await Future<void>.delayed(Duration.zero);
    },
    verify: (bloc) {
      verify(recordParking.call).called(1);
      expect(bloc.state.status, VehicleLinkStatus.connecting);
    },
  );
  for (final fails in [false, true]) {
    blocTest<DashboardBloc, DashboardState>(
      'captures parking on ride stop (location failure: $fails)',
      build: build,
      act: (bloc) async {
        if (fails) {
          when(
            recordParking.call,
          ).thenAnswer((_) async => const Left(Failure.unknown()));
        }
        await start(bloc);
        status
          ..add(VehicleLinkStatus.connected)
          ..add(VehicleLinkStatus.disconnected);
        await Future<void>.delayed(Duration.zero);
        telemetry.add(const VehicleTelemetry(rangeKm: 100));
      },
      verify: (bloc) {
        verify(recordParking.call).called(1);
        expect(bloc.state.status, VehicleLinkStatus.disconnected);
        expect(bloc.state.failure, fails ? const Failure.unknown() : null);
        expect(bloc.state.parked?.place, fails ? null : 'Garage');
        expect(bloc.state.telemetry?.rangeKm, 100);
      },
    );
  }
  blocTest<DashboardBloc, DashboardState>(
    'a live frame replaces the last known snapshot',
    build: build,
    act: (bloc) async {
      await start(bloc);
      telemetry.add(const VehicleTelemetry(rangeKm: 80));
    },
    verify: (bloc) {
      expect(bloc.state.isLastKnown, isFalse);
      expect(bloc.state.lastKnownLabel, isNull);
      expect(bloc.state.telemetry, snapshot.copyWith(rangeKm: 80));
    },
  );
  blocTest<DashboardBloc, DashboardState>(
    'the garage profile drives the estimated range',
    build: build,
    act: (bloc) async {
      await start(bloc);
      profile.add(const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
      telemetry.add(const VehicleTelemetry(fuelStep: 3));
    },
    verify: (bloc) {
      expect(
        bloc.state.profile,
        const VehicleProfile(tankLitres: 5, ratedKmpl: 40),
      );
      expect(bloc.state.rangeEstimate?.km, 100);
      expect(bloc.state.range, '100 km');
    },
  );
  blocTest<DashboardBloc, DashboardState>(
    'no snapshot leaves the readings empty and live',
    build: build,
    setUp: () =>
        when(getLastTelemetry.call).thenAnswer((_) async => const Right(null)),
    act: start,
    verify: (bloc) {
      expect(bloc.state.telemetry, isNull);
      expect(bloc.state.isLastKnown, isFalse);
    },
  );
  test('formats fuel, distance and absent readings', () {
    final state = DashboardState(
      telemetry: snapshot,
      now: () => DateTime.utc(2025),
    );
    expect(state.fuelBars, 5);
    expect(state.fuelLabel, 'Fuel level: 5 of 5 bars');
    expect(state.odometerLabel, '1,428 km travelled');
    expect(state.mileage, '—');
    expect(state.range, '219 km');
  });
  DashboardState fuelled({int? step, VehicleModel? model}) => DashboardState(
    vehicle: PairedVehicle(address: 'unit', name: 'Comet', model: model),
    telemetry: VehicleTelemetry(fuelStep: step),
    now: () => DateTime.utc(2025),
  );
  test('an empty code lights no bars and says so', () {
    final state = fuelled(step: 0x0F);
    expect(state.fuelBars, 0);
    expect(state.isFuelEmpty, isTrue);
    expect(state.fuelLabel, 'Fuel empty');
  });
  test('the gauge size follows the scooter', () {
    final five = fuelled(step: 6, model: VehicleModel.ntorqSmartXonnect);
    expect(five.fuelGaugeBars, 5);
    expect(five.fuelLabel, 'Fuel level: 5 of 5 bars');
    final six = fuelled(step: 3, model: VehicleModel.jupiterU279);
    expect(six.fuelGaugeBars, 6);
    expect(six.fuelLabel, 'Fuel level: 3 of 6 bars');
  });
  test('unknown fuel is not reported as empty', () {
    for (final state in [
      fuelled(),
      DashboardState(now: () => DateTime.utc(2025)),
    ]) {
      expect(state.fuelBars, 0);
      expect(state.isFuelEmpty, isFalse);
      expect(state.fuelLabel, 'Fuel level unknown');
    }
  });
  test('range is calculated, with the cluster value as the fallback', () {
    final cluster = DashboardState(
      telemetry: const VehicleTelemetry(rangeKm: 80),
      now: () => DateTime.utc(2025),
    );
    expect(cluster.rangeEstimate?.km, 80);
    expect(cluster.rangeEstimate?.source, RangeSource.cluster);
    final profiled = DashboardState(
      telemetry: const VehicleTelemetry(fuelStep: 3),
      profile: const VehicleProfile(tankLitres: 5, ratedKmpl: 40),
      now: () => DateTime.utc(2025),
    );
    expect(profiled.rangeEstimate?.km, 100);
    expect(profiled.rangeEstimate?.source, RangeSource.profile);
    expect(profiled.rangeEstimate?.isEstimated, isTrue);
  });
  test('no telemetry or no fuel reading means no estimate', () {
    expect(DashboardState(now: () => DateTime.utc(2025)).rangeEstimate, isNull);
    expect(
      DashboardState(
        telemetry: const VehicleTelemetry(speedKmh: 4),
        now: () => DateTime.utc(2025),
      ).rangeEstimate,
      isNull,
    );
  });
  test('the estimate uses the resolved model of the paired vehicle', () {
    final state = DashboardState(
      vehicle: const PairedVehicle(
        address: 'unit',
        name: 'Comet',
        model: VehicleModel.iqubeU829,
      ),
      telemetry: const VehicleTelemetry(evBatteryPercent: 100),
      profile: const VehicleProfile(fullRangeKm: 90),
      now: () => DateTime.utc(2025),
    );
    expect(state.rangeEstimate?.km, 90);
  });

  group('range smoothing', () {
    blocTest<DashboardBloc, DashboardState>(
      'shows the first range at once and holds later changes until they settle',
      build: () {
        rangeHold = const Duration(milliseconds: 40);
        return build();
      },
      act: (bloc) async {
        await start(bloc);
        status.add(VehicleLinkStatus.connected);
        profile.add(const VehicleProfile(ratedKmpl: 500));
        telemetry.add(const VehicleTelemetry(rangeKm: 100));
        expect(bloc.state.shownRange?.km, 100);
        telemetry.add(const VehicleTelemetry(rangeKm: 120));
        expect(bloc.state.shownRange?.km, 100);
        expect(bloc.state.smoother.settling, isTrue);
        await Future<void>.delayed(const Duration(milliseconds: 120));
      },
      verify: (bloc) {
        expect(bloc.state.shownRange?.km, 120);
        expect(bloc.state.smoother.settling, isFalse);
      },
    );

    blocTest<DashboardBloc, DashboardState>(
      'a flicker that returns to the shown value never changes the display',
      build: () {
        rangeHold = const Duration(milliseconds: 40);
        return build();
      },
      act: (bloc) async {
        await start(bloc);
        status.add(VehicleLinkStatus.connected);
        profile.add(const VehicleProfile(ratedKmpl: 500));
        telemetry
          ..add(const VehicleTelemetry(rangeKm: 100))
          ..add(const VehicleTelemetry(rangeKm: 140))
          ..add(const VehicleTelemetry(rangeKm: 100));
        await Future<void>.delayed(const Duration(milliseconds: 120));
      },
      verify: (bloc) {
        expect(bloc.state.shownRange?.km, 100);
        expect(bloc.state.smoother.settling, isFalse);
      },
    );

    blocTest<DashboardBloc, DashboardState>(
      'a new garage profile re-evaluates the range',
      build: () {
        rangeHold = const Duration(milliseconds: 40);
        return build();
      },
      act: (bloc) async {
        await start(bloc);
        status.add(VehicleLinkStatus.connected);
        profile.add(const VehicleProfile(tankLitres: 5, ratedKmpl: 40));
        telemetry.add(const VehicleTelemetry(fuelStep: 3));
        final before = bloc.state.shownRange?.km;
        profile.add(const VehicleProfile(tankLitres: 5, ratedKmpl: 60));
        expect(bloc.state.shownRange?.km, before);
        await Future<void>.delayed(const Duration(milliseconds: 120));
      },
      verify: (bloc) {
        expect(bloc.state.shownRange?.km, bloc.state.rangeEstimate?.km);
        expect(bloc.state.shownRange?.km, 150);
      },
    );

    blocTest<DashboardBloc, DashboardState>(
      'losing the link resets the smoothing',
      build: () {
        rangeHold = const Duration(milliseconds: 40);
        return build();
      },
      act: (bloc) async {
        await start(bloc);
        status.add(VehicleLinkStatus.connected);
        profile.add(const VehicleProfile(ratedKmpl: 500));
        telemetry
          ..add(const VehicleTelemetry(rangeKm: 100))
          ..add(const VehicleTelemetry(rangeKm: 120));
        status.add(VehicleLinkStatus.disconnected);
        await Future<void>.delayed(const Duration(milliseconds: 120));
      },
      verify: (bloc) {
        expect(bloc.state.smoother.shown, isNull);
        expect(bloc.state.smoother.settling, isFalse);
        expect(bloc.state.shownRange?.km, 120);
      },
    );
  });

  group('range hero state', () {
    DashboardState state({
      VehicleLinkStatus status = VehicleLinkStatus.connected,
      VehicleTelemetry? telemetry,
      VehicleProfile profile = const VehicleProfile(),
    }) => DashboardState(
      status: status,
      telemetry: telemetry,
      profile: profile,
      now: () => DateTime.utc(2025),
    );

    test('shows the hero when connected with an estimate', () {
      final current = state(telemetry: const VehicleTelemetry(rangeKm: 142));
      expect(current.shownRange?.km, 142);
      expect(current.shownRange?.source, RangeSource.cluster);
      expect(current.showsRangeHero, isTrue);
      expect(current.needsRangeSetup, isFalse);
    });

    test('carries the fuel fraction for the gauge', () {
      final current = state(
        telemetry: const VehicleTelemetry(rangeKm: 142, fuelStep: 3),
      );
      expect(current.shownRange?.fraction, isNotNull);
    });

    test(
      'prompts for the garage when the fuel level has no usable mileage',
      () {
        final current = state(
          telemetry: const VehicleTelemetry(fuelStep: 3),
          profile: const VehicleProfile(ratedKmpl: 500),
        );
        expect(current.rangeEstimate, isNull);
        expect(current.needsRangeSetup, isTrue);
        expect(current.showsRangeHero, isTrue);
      },
    );

    test('does not prompt before any fuel level is known', () {
      final current = state(telemetry: const VehicleTelemetry(speedKmh: 3));
      expect(current.needsRangeSetup, isFalse);
      expect(current.showsRangeHero, isFalse);
    });

    test('hides the hero while not connected', () {
      for (final link in [
        VehicleLinkStatus.disconnected,
        VehicleLinkStatus.connecting,
      ]) {
        expect(
          state(
            status: link,
            telemetry: const VehicleTelemetry(rangeKm: 142),
          ).showsRangeHero,
          isFalse,
        );
      }
    });

    test('prompts an electric scooter whose full range is unusable', () {
      final current = DashboardState(
        vehicle: const PairedVehicle(
          address: 'unit',
          name: 'Comet',
          model: VehicleModel.iqubeU829,
        ),
        telemetry: const VehicleTelemetry(evBatteryPercent: 50),
        profile: const VehicleProfile(fullRangeKm: -1),
        now: () => DateTime.utc(2025),
      );
      expect(current.rangeEstimate, isNull);
      expect(current.needsRangeSetup, isTrue);
    });
  });
}
