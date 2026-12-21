import 'package:injectable/injectable.dart';

import '../../../../core/error/guard.dart';
import '../../../../core/error/typedef.dart';
import '../../domain/entities/vehicle_display_info.dart';
import '../../domain/entities/vehicle_settings.dart';
import '../../domain/repositories/vehicle_settings_repository.dart';
import '../data_sources/local/vehicle_settings_local_data_source.dart';
import '../data_sources/remote/vehicle_display_data_source.dart';

@LazySingleton(as: IVehicleSettingsRepository)
class VehicleSettingsRepositoryImpl implements IVehicleSettingsRepository {
  const VehicleSettingsRepositoryImpl({
    required IVehicleSettingsLocalDataSource local,
    required IVehicleDisplayDataSource display,
  }) : _local = local,
       _display = display;

  final IVehicleSettingsLocalDataSource _local;
  final IVehicleDisplayDataSource _display;

  @override
  ResultFuture<VehicleSettings?> load() => guard(() async {
    final settings = _local.read();
    if (settings != null) {
      await _display.reload();
    }
    return settings;
  });

  @override
  ResultFuture<void> save({required VehicleSettings settings}) =>
      guard(() async {
        await _local.save(settings: settings);
        await _display.reload();
      });

  @override
  ResultFuture<void> sendToDisplay({required VehicleSettings settings}) =>
      guard(() async {
        await _local.save(settings: settings);
        await _display.reload();
        await _display.sendText();
      });

  @override
  Stream<VehicleDisplayInfo> watchDisplayInfo() => _display.watch();
}
