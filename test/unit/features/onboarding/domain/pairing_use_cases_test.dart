import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/features/onboarding/domain/entities/vehicle.dart';
import 'package:saddle/features/onboarding/domain/repositories/vehicle_pairing_repository.dart';
import 'package:saddle/features/onboarding/domain/usecases/connect_vehicle_use_case.dart';
import 'package:saddle/features/onboarding/domain/usecases/disconnect_vehicle_use_case.dart';
import 'package:saddle/features/onboarding/domain/usecases/scan_for_vehicle_use_case.dart';

class MockPairingRepository extends Mock implements IVehiclePairingRepository {}

void main() {
  late MockPairingRepository repository;
  const vehicle = Vehicle(id: 'AA', name: 'TVSBT01', rssi: -50);

  setUpAll(() => registerFallbackValue(vehicle));
  setUp(() => repository = MockPairingRepository());

  test('scan forwards to the repository', () async {
    when(repository.scan).thenAnswer((_) async => const Right(vehicle));
    final result = await ScanForVehicleUseCase(repository: repository)();
    expect(result.getRight().toNullable(), vehicle);
  });

  test('connect forwards the vehicle', () async {
    when(
      () => repository.connect(vehicle: any(named: 'vehicle')),
    ).thenAnswer((_) async => const Right(null));
    await ConnectVehicleUseCase(repository: repository)(vehicle: vehicle);
    verify(() => repository.connect(vehicle: vehicle)).called(1);
  });

  test('disconnect forwards to the repository', () async {
    when(repository.disconnect).thenAnswer((_) async => const Right(null));
    await DisconnectVehicleUseCase(repository: repository)();
    verify(repository.disconnect).called(1);
  });
}
