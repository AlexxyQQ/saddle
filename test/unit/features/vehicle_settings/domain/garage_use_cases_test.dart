import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/entities/garage.dart';
import 'package:saddle/core/services/vehicle/domain/entities/vehicle_profile.dart';
import 'package:saddle/features/vehicle_settings/domain/repositories/garage_repository.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/remove_bike_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/rename_bike_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/select_bike_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/update_bike_profile_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/watch_garage_use_case.dart';

class _Repo extends Mock implements IGarageRepository {}

void main() {
  late _Repo repo;

  setUpAll(() => registerFallbackValue(const VehicleProfile()));

  setUp(() {
    repo = _Repo();
    when(
      () => repo.select(address: any(named: 'address')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => repo.rename(
        address: any(named: 'address'),
        name: any(named: 'name'),
      ),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => repo.remove(address: any(named: 'address')),
    ).thenAnswer((_) async => const Right(null));
  });

  test('watch passes the garage through', () async {
    const garage = Garage(selectedAddress: 'AA:01');
    when(() => repo.watch()).thenAnswer((_) => Stream.value(garage));
    expect(await WatchGarageUseCase(repository: repo)().first, garage);
  });

  test('select forwards the address', () async {
    final result = await SelectBikeUseCase(repository: repo)(address: 'AA:01');
    expect(result.isRight(), isTrue);
    verify(() => repo.select(address: 'AA:01')).called(1);
  });

  test('rename trims the name', () async {
    await RenameBikeUseCase(repository: repo)(address: 'AA:01', name: ' Zip ');
    verify(() => repo.rename(address: 'AA:01', name: 'Zip')).called(1);
  });

  test('remove forwards the address', () async {
    await RemoveBikeUseCase(repository: repo)(address: 'AA:01');
    verify(() => repo.remove(address: 'AA:01')).called(1);
  });

  test('update profile forwards the address and profile', () async {
    when(
      () => repo.updateProfile(
        address: any(named: 'address'),
        profile: any(named: 'profile'),
      ),
    ).thenAnswer((_) async => const Right(null));
    const profile = VehicleProfile(tankLitres: 5.8);
    await UpdateBikeProfileUseCase(repository: repo)(
      address: 'AA:01',
      profile: profile,
    );
    verify(
      () => repo.updateProfile(address: 'AA:01', profile: profile),
    ).called(1);
  });
}
