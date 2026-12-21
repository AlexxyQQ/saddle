import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/services/vehicle/domain/enums/vehicle_model.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_display_info.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_settings.dart';
import 'package:saddle/features/vehicle_settings/domain/repositories/vehicle_settings_repository.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/get_vehicle_settings_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/save_vehicle_settings_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/send_vehicle_settings_use_case.dart';
import 'package:saddle/features/vehicle_settings/domain/usecases/watch_vehicle_display_info_use_case.dart';

class _Repo extends Mock implements IVehicleSettingsRepository {}

void main() {
  const settings = VehicleSettings(vehicleName: 'LCD', overspeedKmh: 200);
  late _Repo repo;
  setUpAll(() => registerFallbackValue(settings));
  setUp(() {
    repo = _Repo();
    when(
      () => repo.save(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Right(null));
    when(
      () => repo.sendToDisplay(settings: any(named: 'settings')),
    ).thenAnswer((_) async => const Right(null));
  });

  test('get and watch pass through', () async {
    when(() => repo.load()).thenAnswer((_) async => const Right(settings));
    const info = VehicleDisplayInfo(model: VehicleModel.raider);
    when(() => repo.watchDisplayInfo()).thenAnswer((_) => Stream.value(info));
    expect(
      (await GetVehicleSettingsUseCase(repository: repo)()).getRight(),
      const Some(settings),
    );
    expect(
      await WatchVehicleDisplayInfoUseCase(repository: repo)().first,
      info,
    );
  });

  test('save and send clamp the overspeed alert', () async {
    await SaveVehicleSettingsUseCase(repository: repo)(settings: settings);
    await SendVehicleSettingsUseCase(repository: repo)(
      settings: settings.copyWith(overspeedKmh: 5),
    );
    verify(
      () => repo.save(settings: settings.copyWith(overspeedKmh: 120)),
    ).called(1);
    verify(
      () => repo.sendToDisplay(settings: settings.copyWith(overspeedKmh: 30)),
    ).called(1);
  });

  test('a detected model is not a pick', () {
    const detected = VehicleSettings(
      vehicleName: 'LCD',
      model: VehicleModel.ntorqSmartXonnect,
      detected: true,
    );
    expect(detected.picked, isNull);
    expect(detected.copyWith(detected: false).picked, detected.model);
    expect(detected.overspeedOn, isFalse);
  });

  test('save caps the reject message', () async {
    await SaveVehicleSettingsUseCase(repository: repo)(
      settings: settings.copyWith(rejectSmsText: 'x' * 200),
    );
    verify(
      () => repo.save(
        settings: settings.copyWith(
          overspeedKmh: 120,
          rejectSmsText: 'x' * 160,
        ),
      ),
    ).called(1);
  });
}
