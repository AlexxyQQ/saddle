import 'package:injectable/injectable.dart';

import '../../../../../core/error/app_exception.dart';
import '../../../../../core/services/vehicle/domain/entities/vehicle_display_settings.dart';
import '../../../../../core/services/vehicle/domain/paired_vehicle_store.dart';
import '../../../../../core/services/vehicle/domain/vehicle_display_settings_store.dart';
import '../../../domain/entities/vehicle_settings.dart';
import 'vehicle_settings_local_data_source.dart';

@LazySingleton(as: IVehicleSettingsLocalDataSource)
class PreferencesVehicleSettingsDataSource
    implements IVehicleSettingsLocalDataSource {
  const PreferencesVehicleSettingsDataSource({
    required IPairedVehicleStore pairedStore,
    required IVehicleDisplaySettingsStore displayStore,
  }) : _pairedStore = pairedStore,
       _displayStore = displayStore;

  final IPairedVehicleStore _pairedStore;
  final IVehicleDisplaySettingsStore _displayStore;

  @override
  VehicleSettings? read() {
    final vehicle = _pairedStore.read();
    if (vehicle == null) {
      return null;
    }
    final display = _displayStore.read();
    return VehicleSettings(
      vehicleName: vehicle.name,
      model: vehicle.model,
      detected: vehicle.detected,
      riderName: display.riderName,
      lineOne: display.lineOne,
      lineTwo: display.lineTwo,
      pinnedDisplay: display.pinnedDisplay,
      overspeedKmh: display.overspeedKmh,
      showWeather: display.showWeather,
      showPlace: display.showPlace,
      showTurns: display.showTurns,
      showCaller: display.showCaller,
      callButtons: display.callButtons,
      rejectSms: display.rejectSms,
      nativeMusic: display.nativeMusic,
      messageCounts: display.messageCounts,
      rejectSmsText: display.rejectSmsText,
    );
  }

  @override
  Future<void> save({required VehicleSettings settings}) async {
    final vehicle = _pairedStore.read();
    if (vehicle == null) {
      throw const CacheMissException();
    }
    await _pairedStore.save(
      vehicle: vehicle.copyWith(
        model: settings.model,
        detected: settings.model != null && settings.detected,
      ),
    );
    await _displayStore.save(
      settings: VehicleDisplaySettings(
        riderName: settings.riderName.trim(),
        lineOne: settings.lineOne.trim(),
        lineTwo: settings.lineTwo.trim(),
        pinnedDisplay: settings.pinnedDisplay,
        overspeedKmh: settings.overspeedKmh,
        showWeather: settings.showWeather,
        showPlace: settings.showPlace,
        showTurns: settings.showTurns,
        showCaller: settings.showCaller,
        callButtons: settings.callButtons,
        rejectSms: settings.rejectSms,
        nativeMusic: settings.nativeMusic,
        messageCounts: settings.messageCounts,
        rejectSmsText: settings.rejectSmsText.trim(),
      ),
    );
  }
}
