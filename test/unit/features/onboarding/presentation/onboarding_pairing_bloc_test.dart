import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/failure.dart';
import 'package:saddle/features/app_settings/domain/usecases/set_has_onboarded_use_case.dart';
import 'package:saddle/features/onboarding/domain/entities/vehicle.dart';
import 'package:saddle/features/onboarding/domain/enums/pairing_status.dart';
import 'package:saddle/features/onboarding/domain/usecases/connect_vehicle_use_case.dart';
import 'package:saddle/features/onboarding/domain/usecases/disconnect_vehicle_use_case.dart';
import 'package:saddle/features/onboarding/domain/usecases/scan_for_vehicle_use_case.dart';
import 'package:saddle/features/onboarding/presentation/bloc/pairing/onboarding_pairing_bloc.dart';

class MockScan extends Mock implements ScanForVehicleUseCase {}

class MockConnect extends Mock implements ConnectVehicleUseCase {}

class MockDisconnect extends Mock implements DisconnectVehicleUseCase {}

class MockSetHasOnboarded extends Mock implements SetHasOnboardedUseCase {}

void main() {
  const vehicle = Vehicle(id: 'C0:FF:EE', name: 'TVSBT01', rssi: -61);
  const failure = Failure(messageKey: 'common.errors.bluetooth.poweredOff');
  const ready = OnboardingPairingState(
    status: PairingStatus.ready,
    vehicle: vehicle,
  );
  const connected = OnboardingPairingState(
    status: PairingStatus.connected,
    vehicle: vehicle,
  );
  late MockScan scan;
  late MockConnect connect;
  late MockDisconnect disconnect;
  late MockSetHasOnboarded setHasOnboarded;

  setUpAll(() => registerFallbackValue(vehicle));

  setUp(() {
    scan = MockScan();
    connect = MockConnect();
    disconnect = MockDisconnect();
    setHasOnboarded = MockSetHasOnboarded();
    when(scan.call).thenAnswer((_) async => const Right(vehicle));
    when(
      () => connect(vehicle: any(named: 'vehicle')),
    ).thenAnswer((_) async => const Right(null));
    when(disconnect.call).thenAnswer((_) async => const Right(null));
    when(
      () => setHasOnboarded(value: any(named: 'value')),
    ).thenAnswer((_) async => const Right(null));
  });

  OnboardingPairingBloc build() => OnboardingPairingBloc(
    scanForVehicle: scan,
    connectVehicle: connect,
    disconnectVehicle: disconnect,
    setHasOnboarded: setHasOnboarded,
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'a scan that finds a vehicle makes it ready to connect',
    build: build,
    act: (bloc) => bloc.add(const PairingStarted()),
    expect: () => [const OnboardingPairingState(), ready],
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'a failed scan reports the failure',
    build: build,
    setUp: () => when(scan.call).thenAnswer((_) async => const Left(failure)),
    act: (bloc) => bloc.add(const PairingStarted()),
    expect: () => [
      const OnboardingPairingState(),
      const OnboardingPairingState(
        status: PairingStatus.failure,
        failure: failure,
      ),
    ],
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'connecting the found vehicle locks it in',
    build: build,
    seed: () => ready,
    act: (bloc) => bloc.add(const PairingConnectRequested()),
    expect: () => [ready.copyWith(status: PairingStatus.pairing), connected],
    verify: (_) => verify(() => connect(vehicle: vehicle)).called(1),
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'connecting before a vehicle is found does nothing',
    build: build,
    act: (bloc) => bloc.add(const PairingConnectRequested()),
    expect: () => <OnboardingPairingState>[],
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'a failed connection keeps the vehicle and offers a retry',
    build: build,
    seed: () => ready,
    setUp: () => when(
      () => connect(vehicle: any(named: 'vehicle')),
    ).thenAnswer((_) async => const Left(failure)),
    act: (bloc) => bloc.add(const PairingConnectRequested()),
    expect: () => [
      ready.copyWith(status: PairingStatus.pairing),
      ready.copyWith(status: PairingStatus.failure, failure: () => failure),
    ],
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'finishing after connecting stores that onboarding is done',
    build: build,
    seed: () => connected,
    act: (bloc) => bloc.add(const PairingFinished()),
    expect: () => [
      connected.copyWith(isCompleting: true),
      connected.copyWith(isCompleted: true),
    ],
    verify: (_) => verify(() => setHasOnboarded(value: true)).called(1),
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'finishing before connecting is ignored',
    build: build,
    seed: () => ready,
    act: (bloc) => bloc.add(const PairingFinished()),
    expect: () => <OnboardingPairingState>[],
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'pairing later completes onboarding without a vehicle',
    build: build,
    seed: () => const OnboardingPairingState(
      status: PairingStatus.failure,
      failure: failure,
    ),
    act: (bloc) => bloc.add(const PairingSkipped()),
    expect: () => [
      const OnboardingPairingState(
        status: PairingStatus.failure,
        isCompleting: true,
      ),
      const OnboardingPairingState(
        status: PairingStatus.failure,
        isCompleted: true,
      ),
    ],
    verify: (_) => verifyNever(() => connect(vehicle: any(named: 'vehicle'))),
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'pairing later is not offered while the link is being set up',
    build: build,
    seed: () => ready.copyWith(status: PairingStatus.pairing),
    act: (bloc) => bloc.add(const PairingSkipped()),
    expect: () => <OnboardingPairingState>[],
  );

  blocTest<OnboardingPairingBloc, OnboardingPairingState>(
    'a failed save keeps the page open with the failure',
    build: build,
    seed: () => connected,
    setUp: () => when(
      () => setHasOnboarded(value: any(named: 'value')),
    ).thenAnswer((_) async => const Left(failure)),
    act: (bloc) => bloc.add(const PairingFinished()),
    expect: () => [
      connected.copyWith(isCompleting: true),
      connected.copyWith(failure: () => failure),
    ],
  );

  test('closing the page drops the vehicle link', () async {
    await build().close();
    verify(disconnect.call).called(1);
  });

  group('state', () {
    test('the primary action follows the status', () {
      expect(const OnboardingPairingState().primaryEvent, isNull);
      expect(ready.primaryEvent, const PairingConnectRequested());
      expect(connected.primaryEvent, const PairingFinished());
      expect(
        const OnboardingPairingState(
          status: PairingStatus.failure,
        ).primaryEvent,
        const PairingRetried(),
      );
      expect(connected.copyWith(isCompleting: true).primaryEvent, isNull);
    });

    test('back is blocked while the link is set up or saved', () {
      expect(ready.canGoBack, isTrue);
      expect(ready.copyWith(status: PairingStatus.pairing).canGoBack, isFalse);
      expect(connected.copyWith(isCompleting: true).canGoBack, isFalse);
    });
  });
}
