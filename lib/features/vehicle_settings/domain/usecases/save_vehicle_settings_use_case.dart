import 'package:injectable/injectable.dart';

import '../../../../core/error/typedef.dart';
import '../../../../core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import '../../../../core/services/vehicle/domain/reject_message.dart';
import '../entities/vehicle_settings.dart';
import '../repositories/vehicle_settings_repository.dart';

@lazySingleton
class SaveVehicleSettingsUseCase {
  const SaveVehicleSettingsUseCase({
    required IVehicleSettingsRepository repository,
  }) : _repository = repository;

  final IVehicleSettingsRepository _repository;

  ResultFuture<void> call({required VehicleSettings settings}) =>
      _repository.save(settings: normalize(settings: settings));

  static VehicleSettings normalize({required VehicleSettings settings}) =>
      settings.copyWith(
        overspeedKmh: settings.overspeedKmh?.clamp(
          VehicleDisplaySettings.minOverspeedKmh,
          VehicleDisplaySettings.maxOverspeedKmh,
        ),
        rejectSmsText: settings.rejectSmsText.length > RejectMessage.max
            ? settings.rejectSmsText.substring(0, RejectMessage.max)
            : settings.rejectSmsText,
      );
}
