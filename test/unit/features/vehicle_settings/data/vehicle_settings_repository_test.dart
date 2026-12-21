import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:saddle/core/error/app_exception.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/local/vehicle_settings_local_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/data_sources/remote/vehicle_display_data_source.dart';
import 'package:saddle/features/vehicle_settings/data/repositories/vehicle_settings_repository_impl.dart';
import 'package:saddle/features/vehicle_settings/domain/entities/vehicle_settings.dart';

class _Local extends Mock implements IVehicleSettingsLocalDataSource {}

class _Display extends Mock implements IVehicleDisplayDataSource {}

void main() {
  const settings = VehicleSettings(vehicleName: 'LCD', riderName: 'Ayaan');
  late _Local local;
  late _Display display;
  late VehicleSettingsRepositoryImpl repo;
  setUpAll(() => registerFallbackValue(settings));
  setUp(() {
    local = _Local();
    display = _Display();
    when(() => display.reload()).thenAnswer((_) async {});
    when(() => display.sendText()).thenAnswer((_) async {});
    when(
      () => local.save(settings: any(named: 'settings')),
    ).thenAnswer((_) async {});
    repo = VehicleSettingsRepositoryImpl(local: local, display: display);
  });

  test('load reloads the link only when a vehicle is paired', () async {
    when(() => local.read()).thenReturn(null);
    expect((await repo.load()).getRight().toNullable(), isNull);
    verifyNever(() => display.reload());
    when(() => local.read()).thenReturn(settings);
    expect((await repo.load()).getRight().toNullable(), settings);
    verify(() => display.reload()).called(1);
  });

  test('save stores then reloads, send also writes the display', () async {
    expect((await repo.save(settings: settings)).isRight(), isTrue);
    expect((await repo.sendToDisplay(settings: settings)).isRight(), isTrue);
    verify(() => local.save(settings: settings)).called(2);
    verify(() => display.reload()).called(2);
    verify(() => display.sendText()).called(1);
  });

  test('errors become failures', () async {
    when(() => display.sendText()).thenThrow(
      const BluetoothException(reason: BluetoothFailureReason.connectionFailed),
    );
    expect((await repo.sendToDisplay(settings: settings)).isLeft(), isTrue);
    when(() => local.read()).thenThrow(const StorageException());
    expect((await repo.load()).isLeft(), isTrue);
  });
}
